#!/usr/bin/env bash
# Seed the OpenShift pull credential needed to install operators on ARO HCP.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib.sh
source "${SCRIPT_DIR}/lib.sh"

require_cmd oc
load_tf
export KUBECONFIG="${KUBECONFIG_PATH}"

existing_pull_secret=$(oc get secret additional-pull-secret -n kube-system --ignore-not-found -o name)
if [[ -n "${existing_pull_secret}" ]]; then
  log "kube-system/additional-pull-secret already present"
  exit 0
fi

pull_secret_file="${PULL_SECRET_PATH:-}"
if [[ -n "${pull_secret_file}" ]]; then
  pull_secret_file="$(expand_home_path "${pull_secret_file}")"
  [[ -s "${pull_secret_file}" ]] || die "PULL_SECRET_PATH must point to a nonempty dockerconfigjson file"
  source_label="${pull_secret_file}"
else
  vault="${KEY_VAULT_NAME:-$(resolve_tf key_vault_name || true)}"
  secret="${PULL_SECRET_KEY_VAULT_SECRET_NAME:-$(resolve_tf pull_secret_key_vault_secret_name || true)}"
  secret="${secret:-redhat-pull-secret}"
  [[ -n "${vault}" ]] || die "Set PULL_SECRET_PATH or configure the pull secret in Key Vault"
  require_cmd az
  pull_secret_file=$(mktemp)
  trap 'rm -f -- "${pull_secret_file}"' EXIT
  if ! az keyvault secret show --vault-name "${vault}" --name "${secret}" --query value -o tsv >"${pull_secret_file}" || [[ ! -s "${pull_secret_file}" ]]; then
    die "Could not read a pull secret from Key Vault ${vault}/${secret}; set PULL_SECRET_PATH or configure the Key Vault secret"
  fi
  source_label="Key Vault ${vault}/${secret}"
fi

log "Creating kube-system/additional-pull-secret from ${source_label}"
oc create secret generic additional-pull-secret \
  -n kube-system \
  --type=kubernetes.io/dockerconfigjson \
  --from-file=".dockerconfigjson=${pull_secret_file}"
