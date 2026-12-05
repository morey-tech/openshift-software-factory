#!/usr/bin/env bash
# Shared helpers for ARO HCP deployment scripts.
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TF_DIR="${TF_DIR:-${ROOT_DIR}/root}"
CLUSTER="${CLUSTER:-aro-public}"
TFVARS="${TFVARS:-${ROOT_DIR}/../clusters/${CLUSTER}/terraform.tfvars}"
CLUSTER_DIR="${CLUSTER_DIR:-$(dirname "${TFVARS}")}"
PLATFORM_TFVARS="${PLATFORM_TFVARS:-${CLUSTER_DIR}/aro.tfvars}"
export TF_DATA_DIR="${TF_DATA_DIR:-${CLUSTER_DIR}/.terraform}"

log() {
  printf '[%s] %s\n' "$(date -u +'%Y-%m-%dT%H:%M:%SZ')" "$*"
}

die() {
  log "ERROR: $*"
  exit 1
}

require_cmd() {
  local cmd="$1"
  command -v "${cmd}" >/dev/null 2>&1 || die "Required command not found: ${cmd}"
}

expand_home_path() {
  local path="$1"
  if [[ "${path}" == \~/* ]]; then
    path="${HOME:?HOME is required for a path starting with ~/}/${path#\~/}"
  fi
  printf '%s\n' "${path}"
}

# Read simple scalar assignments from the profile when there is no state yet.
tfvars_get() {
  local key="$1"
  local file val
  for file in "${PLATFORM_TFVARS}" "${TFVARS}"; do
    [[ -f "${file}" ]] || continue
    val="$(awk -v k="${key}" '
    $1 == k && $2 == "=" {
      val = $3
      gsub(/^"|"$/, "", val)
      print val
      exit
    }
    ' "${file}")"
    if [[ -n "${val}" ]]; then
      printf '%s\n' "${val}"
      return
    fi
  done
  return 1
}

tf_output() {
  local name="$1"
  terraform -chdir="${TF_DIR}" output -raw "${name}"
}

# Prefer terraform output (after apply); fall back to terraform.tfvars (pre-apply).
resolve_tf() {
  local name="$1"
  local val=""
  val="$(terraform -chdir="${TF_DIR}" output -raw "${name}" 2>/dev/null || true)"
  if [[ -n "${val}" && "${val}" != "null" ]]; then
    printf '%s\n' "${val}"
    return 0
  fi
  tfvars_get "${2:-${name}}"
}

load_tf() {
  CLUSTER_NAME="${CLUSTER_NAME:-$(resolve_tf cluster_name name || true)}"
  RESOURCE_GROUP="${RESOURCE_GROUP:-$(resolve_tf resource_group_name || true)}"
  LOCATION="${LOCATION:-$(resolve_tf location region || true)}"
  MANAGED_RESOURCE_GROUP="${MANAGED_RESOURCE_GROUP:-$(resolve_tf managed_resource_group_name || true)}"
  API_VISIBILITY="${API_VISIBILITY:-$(resolve_tf api_visibility || true)}"
  INGRESS_VISIBILITY="${INGRESS_VISIBILITY:-$(resolve_tf ingress_visibility || true)}"

  : "${CLUSTER_NAME:?cluster name required (terraform output or clusters/<profile>/terraform.tfvars)}"
  : "${RESOURCE_GROUP:=${CLUSTER_NAME}-rg}"
  : "${LOCATION:?region required (terraform output or clusters/<profile>/terraform.tfvars)}"
  : "${MANAGED_RESOURCE_GROUP:=${CLUSTER_NAME}-managed}"
  : "${KUBECONFIG_PATH:=${CLUSTER_DIR}/kubeconfig}"
  : "${API_VERSION:=2026-06-30-preview}"
  : "${EXTERNAL_AUTH_NAME:=entra}"
  : "${APP_DISPLAY_NAME:=${CLUSTER_NAME}-auth}"
  : "${API_VISIBILITY:=Public}"
  : "${INGRESS_VISIBILITY:=Public}"
}

subscription_id() {
  az account show --query id -o tsv
}

# Standalone "aro-hcp" (legacy wheel) registers the same commands as unified "aro" but
# does not send certificateSigningRequest on requestAdminCredential.
assert_unified_aro_extension_for_hcp() {
  require_cmd az
  require_cmd jq
  if az extension list -o json 2>/dev/null | jq -e 'any(.[]; .name == "aro-hcp")' >/dev/null; then
    die "Standalone az extension \"aro-hcp\" is installed and shadows the unified \"aro\" extension. Admin credentials require unified aro (CSR support). Remove the legacy extension and install or upgrade aro:

  az extension remove --name aro-hcp
  az extension add --name aro --upgrade

See docs/prerequisites/account.md#operator-tooling"
  fi
  if ! az aro hcp -h >/dev/null 2>&1; then
    die "az aro hcp is not available. Install the unified aro extension:

  az extension add --name aro --upgrade

See docs/prerequisites/account.md#operator-tooling"
  fi
}

cluster_exists() {
  az aro hcp cluster show \
    --resource-group "${RESOURCE_GROUP}" \
    --name "${CLUSTER_NAME}" \
    >/dev/null 2>&1
}

external_auth_exists() {
  az aro hcp cluster external-auth show \
    --resource-group "${RESOURCE_GROUP}" \
    --cluster-name "${CLUSTER_NAME}" \
    --name "${EXTERNAL_AUTH_NAME}" \
    >/dev/null 2>&1
}

ensure_kubeconfig_dir() {
  mkdir -p "$(dirname "${KUBECONFIG_PATH}")"
}

prepare_terraform_inputs() {
  require_cmd jq
  local pull_secret="${PULL_SECRET_PATH:-${TF_VAR_pull_secret_path:-}}"
  local jump_public_key="${TF_VAR_jump_ssh_public_key:-}"
  local jump_private_key_path="${TF_VAR_jump_ssh_private_key_path:-}"

  if [[ -n "${pull_secret}" ]]; then
    pull_secret="$(expand_home_path "${pull_secret}")"
    [[ -f "${pull_secret}" ]] || die "Missing pull secret file ${pull_secret}"
    pull_secret="$(cd "$(dirname "${pull_secret}")" && pwd)/$(basename "${pull_secret}")"
  fi
  if [[ -f "${CLUSTER_DIR}/jump.pub" ]]; then
    jump_public_key="$(cat "${CLUSTER_DIR}/jump.pub")"
    jump_private_key_path="${CLUSTER_DIR}/jump"
  fi

  TF_VAR_operator_inputs="$(jq -cn \
    --arg pull_secret_path "${pull_secret}" \
    --arg jump_ssh_public_key "${jump_public_key}" \
    --arg jump_ssh_private_key_path "${jump_private_key_path}" \
    --arg jump_ssh_source_prefix "${TF_VAR_jump_ssh_source_prefix:-}" \
    '$ARGS.named | with_entries(select(.value != ""))')"
  export TF_VAR_operator_inputs
}

# Unique redirect URIs in first-seen order. Empty arguments are skipped.
collect_redirect_uris() {
  local -a out=()
  local uri existing_uri exists
  for uri in "$@"; do
    [[ -n "${uri}" ]] || continue
    exists=0
    for existing_uri in "${out[@]+"${out[@]}"}"; do
      if [[ "${existing_uri}" == "${uri}" ]]; then
        exists=1
        break
      fi
    done
    if [[ "${exists}" -eq 0 ]]; then
      out+=("${uri}")
    fi
  done
  if ((${#out[@]} > 0)); then
    printf '%s\n' "${out[@]}"
  fi
}

existing_entra_redirect_uris() {
  [[ -n "${CLIENT_ID:-}" ]] || return 0
  az ad app show --id "${CLIENT_ID}" --query "web.redirectUris[]" -o tsv 2>/dev/null || true
}

# Merge console and localhost callbacks with URIs already on the Entra app.
# Does not rotate the client secret.
sync_entra_redirect_uris() {
  local console_cb="${1:?console callback URL required}"
  [[ -n "${CLIENT_ID:-}" ]] || die "CLIENT_ID is required to update Entra redirect URIs"
  local -a existing=()
  local line
  while IFS= read -r line; do
    [[ -n "${line}" ]] && existing+=("${line}")
  done < <(existing_entra_redirect_uris)

  local -a merged=()
  while IFS= read -r line; do
    [[ -n "${line}" ]] && merged+=("${line}")
  done < <(collect_redirect_uris "${existing[@]+"${existing[@]}"}" "${console_cb}" "http://localhost:8000")

  ((${#merged[@]} > 0)) || die "No Entra redirect URIs to set"
  log "Entra redirect URIs: ${merged[*]}"
  az ad app update --id "${CLIENT_ID}" --web-redirect-uris "${merged[@]}" >/dev/null
  # oc-oidc uses Auth Code + PKCE on a random http://localhost:<port>/. Entra
  # treats an app with a client secret as confidential unless public-client
  # flows are enabled (AADSTS7000218). Native http://localhost allows any port.
  az ad app update --id "${CLIENT_ID}" \
    --is-fallback-public-client true \
    --public-client-redirect-uris "http://localhost" >/dev/null
}
