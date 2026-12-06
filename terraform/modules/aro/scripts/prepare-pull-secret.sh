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

pull_secret_file="$(expand_home_path "${PULL_SECRET_PATH:-}")"
[[ -s "${pull_secret_file}" ]] || die "PULL_SECRET_PATH must point to a nonempty dockerconfigjson file"

log "Creating kube-system/additional-pull-secret from ${pull_secret_file}"
oc create secret generic additional-pull-secret \
  -n kube-system \
  --type=kubernetes.io/dockerconfigjson \
  --from-file=".dockerconfigjson=${pull_secret_file}"
