resource "terraform_data" "jumpbox_prereqs" {
  count = var.cluster.enable_bastion ? 1 : 0

  lifecycle {
    precondition {
      condition     = can(cidrhost(var.cluster.bastion_ssh_source_cidr, 0))
      error_message = "cluster.bastion_ssh_source_cidr must be a CIDR when the bastion is enabled."
    }
    precondition {
      condition     = length(trimspace(var.cluster.bastion_ssh_public_key)) > 0
      error_message = "The bastion needs an SSH public key. Generate one with make cluster.<profile>.jump-key."
    }
  }
}

module "jumpbox" {
  count  = var.cluster.enable_bastion ? 1 : 0
  source = "./modules/jumpbox"

  resource_group_name  = module.network.resource_group_name
  location             = module.network.location
  tags                 = merge(var.cluster.tags, { project = "aro-hcp-reference" })
  cluster_name         = var.cluster.name
  vnet_name            = module.network.vnet_name
  address_prefix       = module.network.address_prefix
  subnet_prefix        = var.aro.jump_subnet_prefix
  ssh_source_prefix    = var.cluster.bastion_ssh_source_cidr
  vm_size              = "Standard_D2s_v6"
  admin_username       = "fedora"
  ssh_public_key       = var.cluster.bastion_ssh_public_key
  ssh_private_key_path = var.cluster.bastion_ssh_private_key_path

  depends_on = [terraform_data.jumpbox_prereqs]
}
