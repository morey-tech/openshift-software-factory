# Operator config for Terraform. Copy to clusters/<name>/terraform.tfvars (gitignored except examples).
# make cluster.<name>.plan/apply/destroy pass this file with -var-file.

location     = "uksouth"
cluster_name = "my-cluster"

# Optional. Omit to derive from cluster_name:
#   resource_group_name          = "<cluster_name>-rg"
#   managed_resource_group_name  = "<cluster_name>-managed"
#   vnet_name                    = "<cluster_name>-vnet"
#   subnet_name                  = "<cluster_name>-worker"
#   vnet_integration_subnet_name = "<cluster_name>-integration"
#   nsg_name                     = "<cluster_name>-nsg"

# Cluster stream (X.Y). Plan fails if this stream is not enabled in location.
cluster_version = "4.22"
cluster_channel = "stable"

# Default node pool (np-1). Extra pools belong in node_pools.
# Fields match az aro hcp cluster nodepool create (labels, taints, autoscaling,
# disk, encryption-at-host, auto-repair, drain timeout, subnet_id).
# availability_zone is Azure zone 1/2/3 (not uksouth-1). Omit to leave unpinned.
# Optional CLI flags (subnet_id, disk_*, auto_repair, taints, …) are omitted from ARM when unset.
node_pool_version = "4.22.9"
node_pool_channel = "stable"

node_pools = {
  np-1 = {
    vm_size           = "Standard_D4s_v6"
    replicas          = 2
    availability_zone = "1"
  }
}

# Create-time only; cannot change in place.
api_visibility     = "Public"
ingress_visibility = "Public"

# Optional Fedora jump VM + public IP for sshuttle into the VNet.
enable_jumpbox = false
# Required when enable_jumpbox is true. SSH 22 from this CIDR only (use your /32).
# jump_ssh_source_prefix = "1.2.3.4/32"

# Optional Red Hat pull secret to store in Key Vault for cluster preparation.
# Relative paths resolve from the Terraform root module.
# pull_secret_path = "../tmp/pull-secret.txt"
# pull_secret_key_vault_secret_name = "redhat-pull-secret"

# Terraform provisions Entra external authentication for OpenShift by default.
# enable_external_auth = false
