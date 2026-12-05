#!/usr/bin/env bash
# List available ARO HCP versions without initializing Terraform or using state.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib.sh
source "${SCRIPT_DIR}/lib.sh"

main() {
  require_cmd az
  local location="${LOCATION:-$(tfvars_get region || true)}"
  : "${location:?region required in clusters/<profile>/terraform.tfvars}"
  log "Listing enabled HCP versions in ${location}"
  az aro hcp get-versions --location "${location}" \
    --subscription "${ARM_SUBSCRIPTION_ID:-$(subscription_id)}" --output table
}

main "$@"
