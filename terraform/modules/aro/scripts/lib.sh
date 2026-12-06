#!/usr/bin/env bash
# Shared helpers for ARO HCP deployment scripts.
set -euo pipefail

TERRAFORM_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
TF_DIR="${TF_DIR:-${TERRAFORM_DIR}/roots/aro}"
CLUSTER="${CLUSTER:-aro-public}"
TFVARS="${TFVARS:-${TERRAFORM_DIR}/clusters/${CLUSTER}/terraform.tfvars}"
CLUSTER_DIR="${CLUSTER_DIR:-$(dirname "${TFVARS}")}"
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
  [[ -f "${TFVARS}" ]] || return 1
  awk -v k="${key}" '
    $1 == k && $2 == "=" {
      val = $3
      gsub(/^"|"$/, "", val)
      print val
      exit
    }
  ' "${TFVARS}"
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

ensure_kubeconfig_dir() {
  mkdir -p "$(dirname "${KUBECONFIG_PATH}")"
}

prepare_terraform_inputs() {
  require_cmd jq
  local bastion_public_key="${TF_VAR_bastion_ssh_public_key:-${TF_VAR_jump_ssh_public_key:-}}"
  local bastion_private_key_path="${TF_VAR_bastion_ssh_private_key_path:-${TF_VAR_jump_ssh_private_key_path:-}}"

  if [[ -f "${CLUSTER_DIR}/jump.pub" ]]; then
    bastion_public_key="$(cat "${CLUSTER_DIR}/jump.pub")"
    bastion_private_key_path="${CLUSTER_DIR}/jump"
  fi

  TF_VAR_operator_inputs="$(jq -cn \
    --arg bastion_ssh_public_key "${bastion_public_key}" \
    --arg bastion_ssh_private_key_path "${bastion_private_key_path}" \
    --arg bastion_ssh_source_cidr "${TF_VAR_bastion_ssh_source_cidr:-${TF_VAR_jump_ssh_source_prefix:-}}" \
    '$ARGS.named | with_entries(select(.value != ""))')"
  export TF_VAR_operator_inputs
}
