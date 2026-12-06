#!/usr/bin/env bats

setup() {
  export PATH="${BATS_TEST_DIRNAME}/bin:${PATH}"
  export CLUSTER=public
  export TFVARS="${BATS_TEST_TMPDIR}/cluster.tfvars"
  cat >"${TFVARS}" <<'EOF'
location = "uksouth"
cluster_name = "test-cluster"
resource_group_name = "test-rg"
api_visibility = "Public"
EOF
}

@test "plan preparation ignores the operator pull-secret file" {
  export PULL_SECRET_PATH="${BATS_TEST_TMPDIR}/missing-pull-secret.json"
  run bash -c 'source "$1"; prepare_terraform_inputs; jq -e "has(\"pull_secret_path\") | not" <<<"$TF_VAR_operator_inputs"' \
    _ "${BATS_TEST_DIRNAME}/../../scripts/lib.sh"
  [ "$status" -eq 0 ]
}

@test "ensure-pull-secret skips when kube-system/additional-pull-secret exists" {
  export OC_HAS_ADDITIONAL_PULL_SECRET=1
  run bash "${BATS_TEST_DIRNAME}/../../scripts/prepare-pull-secret.sh"
  [ "$status" -eq 0 ]
  [[ "$output" == *"already present"* ]]
}

@test "ensure-pull-secret applies dockerconfigjson from PULL_SECRET_PATH" {
  export OC_HAS_ADDITIONAL_PULL_SECRET=0
  export PULL_SECRET_PATH="${BATS_TEST_DIRNAME}/testdata/pull-secret.json"
  run bash "${BATS_TEST_DIRNAME}/../../scripts/prepare-pull-secret.sh"
  [ "$status" -eq 0 ]
  [[ "$output" == *"from ${PULL_SECRET_PATH}"* ]]
  [[ "$output" == *"additional-pull-secret"* ]]
}

@test "ensure-pull-secret fails when the local file is missing" {
  unset PULL_SECRET_PATH
  export OC_HAS_ADDITIONAL_PULL_SECRET=0
  run bash "${BATS_TEST_DIRNAME}/../../scripts/prepare-pull-secret.sh"
  [ "$status" -ne 0 ]
  [[ "$output" == *"PULL_SECRET_PATH"* ]]
}

@test "prepare-pull-secret stops when the secret lookup is forbidden" {
  export OC_PULL_SECRET_LOOKUP_FORBIDDEN=1
  export PULL_SECRET_PATH="${BATS_TEST_DIRNAME}/testdata/pull-secret.json"
  run bash "${BATS_TEST_DIRNAME}/../../scripts/prepare-pull-secret.sh"
  [ "$status" -ne 0 ]
  [[ "$output" == *"Forbidden"* ]]
  [[ "$output" != *"mock oc create"* ]]
}
