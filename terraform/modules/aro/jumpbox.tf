resource "terraform_data" "jumpbox_prereqs" {
  count = var.aro.enable_jumpbox ? 1 : 0

  lifecycle {
    precondition {
      condition     = can(cidrhost(var.aro.jump_ssh_source_prefix, 0))
      error_message = "jump_ssh_source_prefix must be a CIDR (for example 1.2.3.4/32) when enable_jumpbox is true."
    }
    precondition {
      condition     = length(trimspace(var.aro.jump_ssh_public_key)) > 0
      error_message = "jump_ssh_public_key is required when enable_jumpbox is true. Run: make cluster.<name>.jump-key"
    }
  }
}

module "jumpbox" {
  count  = var.aro.enable_jumpbox ? 1 : 0
  source = "./modules/jumpbox"

  resource_group_name  = module.network.resource_group_name
  location             = module.network.location
  tags                 = merge(var.cluster.tags, { project = "aro-hcp-reference" })
  cluster_name         = var.cluster.name
  vnet_name            = module.network.vnet_name
  address_prefix       = module.network.address_prefix
  subnet_prefix        = var.aro.jump_subnet_prefix
  ssh_source_prefix    = var.aro.jump_ssh_source_prefix
  vm_size              = "Standard_D2s_v6"
  admin_username       = "fedora"
  ssh_public_key       = var.aro.jump_ssh_public_key
  ssh_private_key_path = var.aro.jump_ssh_private_key_path

  depends_on = [terraform_data.jumpbox_prereqs]
}
