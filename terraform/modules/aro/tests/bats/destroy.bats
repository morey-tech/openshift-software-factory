#!/usr/bin/env bats

setup() {
  export PATH="${BATS_TEST_DIRNAME}/bin:${PATH}"
  export CLUSTER="test-cluster"
  export TFVARS="${BATS_TEST_DIRNAME}/tmp/clusters/test-cluster/terraform.tfvars"
  mkdir -p "${BATS_TEST_DIRNAME}/tmp/clusters/test-cluster"
  cat >"${TFVARS}" <<'EOF'
location = "uksouth"
cluster_name = "test-cluster"
resource_group_name = "test-rg"
managed_resource_group_name = "test-cluster-managed"
node_pools = {
  np-1 = {
    vm_size  = "Standard_D4s_v6"
    replicas = 2
  }
}
EOF
}

@test "destroy removes node pool from state then full destroy" {
  run bash "${BATS_TEST_DIRNAME}/../../scripts/destroy.sh"
  [ "$status" -eq 0 ]
  [[ "$output" == *"terraform state rm module.aro.module.cluster.azapi_resource.node_pool[\"np-1\"]"* ]]
  [[ "$output" == *"terraform destroy -auto-approve"* ]]
  [[ "$output" == *"-var-file="* ]]
  [[ "$output" != *"-target=azapi_resource.hcp_cluster"* ]]

  local rm_line destroy_line
  rm_line="$(echo "$output" | grep -n 'terraform state rm module.aro.module.cluster.azapi_resource.node_pool\["np-1"\]' | head -1 | cut -d: -f1)"
  destroy_line="$(echo "$output" | grep -n "terraform destroy -auto-approve" | head -1 | cut -d: -f1)"
  [ "${rm_line}" -lt "${destroy_line}" ]
}

@test "destroy skips state rm when node pool is absent from state" {
  TF_STATE_HAS_NODE_POOL=0 run bash "${BATS_TEST_DIRNAME}/../../scripts/destroy.sh"
  [ "$status" -eq 0 ]
  [[ "$output" == *"skipping state rm"* ]]
  [[ "$output" != *"terraform state rm module.aro.module.cluster.azapi_resource.node_pool"* ]]
}

@test "vnet integration subnet depends on other vnet writers" {
  local net="${BATS_TEST_DIRNAME}/../../modules/network/main.tf"
  run grep -A30 'resource "azapi_resource" "vnet_integration_subnet"' "${net}"
  [ "$status" -eq 0 ]
  [[ "$output" == *"azurerm_subnet.worker"* ]]
  [[ "$output" == *"azurerm_subnet_network_security_group_association.worker"* ]]
}

@test "Make plans use only the selected profile and its state" {
  local terraform_dir="${BATS_TEST_TMPDIR}/terraform"
  local source_dir="${BATS_TEST_DIRNAME}/../../../.."
  local blue="$terraform_dir/clusters/blue"
  local green="$terraform_dir/clusters/green"
  mkdir -p "$blue" "$green" "$terraform_dir/modules/aro/scripts"
  cp "$source_dir/Makefile" "$source_dir/Makefile.cluster" "$terraform_dir/"
  cp "$source_dir/modules/aro/Makefile.cluster" "$terraform_dir/modules/aro/"
  cp "$source_dir/modules/aro/scripts/lib.sh" "$terraform_dir/modules/aro/scripts/"
  for profile in "$blue" "$green"; do
    printf 'aro\n' > "$profile/platform"
    touch "$profile/terraform.tfvars"
  done
  touch "$blue/aro.tfvars"

  TF_WORKSPACE=unrelated run make -C "$terraform_dir" cluster.blue.plan
  [ "$status" -eq 0 ]
  [[ "$output" == *"-backend-config=path=$blue/infrastructure.tfstate"* ]]
  [[ "$output" == *"TF_DATA_DIR=$blue/.terraform TF_WORKSPACE=default"* ]]
  [[ "$output" == *"TF_DIR=$terraform_dir/roots/aro"* ]]
  [[ "$output" == *"-var-file=$blue/terraform.tfvars"* ]]
  [[ "$output" != *"-var-file=$blue/aro.tfvars"* ]]
  [[ "$output" != *"$green"* ]]

  run make -C "$terraform_dir" cluster.green.plan
  [ "$status" -eq 0 ]
  [[ "$output" == *"-backend-config=path=$green/infrastructure.tfstate"* ]]
  [[ "$output" == *"TF_DATA_DIR=$green/.terraform TF_WORKSPACE=default"* ]]
  [[ "$output" == *"TF_DIR=$terraform_dir/roots/aro"* ]]
  [[ "$output" == *"-var-file=$green/terraform.tfvars"* ]]
  [[ "$output" != *"$blue"* ]]
  [[ "$output" != *"$green/aro.tfvars"* ]]
}
