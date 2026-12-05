#!/usr/bin/env bats

setup() {
  export PATH="${BATS_TEST_DIRNAME}/bin:${PATH}"
  export CLUSTER="test-cluster"
  export ROOT_DIR="${BATS_TEST_TMPDIR}/root"
  export JUMP_KEY_PATH="${ROOT_DIR}/clusters/test-cluster/jump"
  mkdir -p "${ROOT_DIR}/clusters/test-cluster"
}

@test "jump key creates clusters/<name>/jump and jump.pub" {
  run env CLUSTER="${CLUSTER}" JUMP_KEY_PATH="${JUMP_KEY_PATH}" bash "${BATS_TEST_DIRNAME}/../../scripts/jump.sh" key
  [ "$status" -eq 0 ]
  [ -f "${JUMP_KEY_PATH}" ]
  [ -f "${JUMP_KEY_PATH}.pub" ]
}

@test "jump key is idempotent when key exists" {
  env CLUSTER="${CLUSTER}" JUMP_KEY_PATH="${JUMP_KEY_PATH}" bash "${BATS_TEST_DIRNAME}/../../scripts/jump.sh" key
  local fingerprint
  fingerprint="$(ssh-keygen -lf "${JUMP_KEY_PATH}.pub")"
  run env CLUSTER="${CLUSTER}" JUMP_KEY_PATH="${JUMP_KEY_PATH}" bash "${BATS_TEST_DIRNAME}/../../scripts/jump.sh" key
  [ "$status" -eq 0 ]
  [[ "$output" == *"already exists"* ]]
  [ "$(ssh-keygen -lf "${JUMP_KEY_PATH}.pub")" = "${fingerprint}" ]
}

@test "plan preparation passes the profile key and CIDR as common bastion inputs" {
  export CLUSTER_DIR="$(dirname "${JUMP_KEY_PATH}")"
  export TF_VAR_bastion_ssh_source_cidr="203.0.113.10/32"
  printf '%s\n' 'test-public-key' >"${JUMP_KEY_PATH}.pub"

  run bash -c 'source "$1"; prepare_terraform_inputs; printf "%s\n" "$TF_VAR_operator_inputs"' \
    _ "${BATS_TEST_DIRNAME}/../../scripts/lib.sh"
  [ "$status" -eq 0 ]
  jq -e --arg path "$JUMP_KEY_PATH" '
    .bastion_ssh_public_key == "test-public-key" and
    .bastion_ssh_private_key_path == $path and
    .bastion_ssh_source_cidr == "203.0.113.10/32"
  ' <<<"$output"
}

@test "sshuttle connect starts daemon and writes pid file" {
  local pidfile="${ROOT_DIR}/clusters/test-cluster/sshuttle.pid"
  export TFVARS="${ROOT_DIR}/clusters/test-cluster/terraform.tfvars"
  cat >"${TFVARS}" <<'EOF'
cluster = {
  name           = "test-cluster"
  region         = "uksouth"
  enable_bastion = true
}
aro = {
  address_prefix = "10.0.0.0/16"
}
EOF
  env CLUSTER="${CLUSTER}" JUMP_KEY_PATH="${JUMP_KEY_PATH}" bash "${BATS_TEST_DIRNAME}/../../scripts/jump.sh" key
  rm -f "${pidfile}"
  TF_MOCK_JUMP=1 run env CLUSTER="${CLUSTER}" TFVARS="${TFVARS}" TF_DATA_DIR="${BATS_TEST_TMPDIR}/tfdata" \
    TF_MOCK_JUMP=1 JUMP_KEY_PATH="${JUMP_KEY_PATH}" SSHUTTLE_PIDFILE="${pidfile}" \
    bash "${BATS_TEST_DIRNAME}/../../scripts/jump.sh" connect
  [ "$status" -eq 0 ]
  [ -f "${pidfile}" ]
  [[ "$output" == *"sshuttle started"* ]]
  run env CLUSTER="${CLUSTER}" JUMP_KEY_PATH="${JUMP_KEY_PATH}" SSHUTTLE_PIDFILE="${pidfile}" \
    bash "${BATS_TEST_DIRNAME}/../../scripts/jump.sh" disconnect
  [ "$status" -eq 0 ]
  [ ! -f "${pidfile}" ]
}

@test "Make routes both sshuttle targets through the selected ARO profile" {
  run make -n -C "${BATS_TEST_DIRNAME}/../../../.." \
    cluster.aro-public.sshuttle.connect cluster.aro-public.sshuttle.disconnect
  [ "$status" -eq 0 ]
  [[ "$output" == *'/jump.sh" "connect"'* ]]
  [[ "$output" == *'/jump.sh" "disconnect"'* ]]
}
