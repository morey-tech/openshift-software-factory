locals {
  oidc_web_hosts = {
    for name, redirect in var.oidc_web_redirects : name =>
    "${redirect.host}.apps.aro.${module.cluster.dns_base_domain_prefix}.${module.cluster.dns_base_domain}"
    if var.cluster.enable_external_auth
  }

  node_pools = {
    for name, pool in var.cluster.worker_pools : name => merge(
      { subnet_id = null },
      try(var.aro.worker_pools[name], {}),
      pool,
      { vm_size = pool.instance_type, channel = pool.release_channel }
    )
  }
}

module "network" {
  source = "./modules/network"

  location                       = var.cluster.region
  cluster_name                   = var.cluster.name
  resource_group_name            = var.aro.resource_group_name
  vnet_name                      = var.aro.vnet_name
  subnet_name                    = var.aro.subnet_name
  vnet_integration_subnet_name   = var.aro.vnet_integration_subnet_name
  nsg_name                       = var.aro.nsg_name
  address_prefix                 = var.aro.address_prefix
  subnet_prefix                  = var.aro.subnet_prefix
  vnet_integration_subnet_prefix = var.aro.vnet_integration_subnet_prefix
  tags                           = var.cluster.tags
}

module "identities" {
  source = "./modules/identities"

  cluster_name        = var.cluster.name
  resource_group_name = module.network.resource_group_name
  location            = module.network.location
  vnet_id             = module.network.vnet_id
  nsg_id              = module.network.nsg_id
  subnet_id           = module.network.worker_subnet_id
  tags                = var.cluster.tags
}

module "cluster" {
  source = "./modules/cluster"

  cluster_name                 = var.cluster.name
  resource_group_name          = module.network.resource_group_name
  resource_group_id            = module.network.resource_group_id
  location                     = module.network.location
  managed_resource_group_name  = var.aro.managed_resource_group_name
  address_prefix               = module.network.address_prefix
  worker_subnet_id             = module.network.worker_subnet_id
  vnet_integration_subnet_id   = module.network.vnet_integration_subnet_id
  nsg_id                       = module.network.nsg_id
  key_vault_name               = module.identities.key_vault_name
  etcd_key_version             = module.identities.etcd_key_version
  etcd_encryption_key_name     = module.identities.etcd_encryption_key_name
  service_identity_id          = module.identities.service_identity_id
  control_plane_operators      = module.identities.control_plane_operators
  data_plane_operators         = module.identities.data_plane_operators
  cluster_identity_ids         = module.identities.cluster_identity_ids
  cluster_version              = var.cluster.version
  cluster_channel              = var.cluster.release_channel
  api_visibility               = var.cluster.api_visibility
  ingress_visibility           = var.cluster.ingress_visibility
  outbound_type                = var.aro.outbound_type
  cluster_image_registry_state = var.aro.cluster_image_registry_state
  vault_visibility             = var.aro.vault_visibility
  pod_cidr                     = var.cluster.pod_cidr
  service_cidr                 = var.cluster.service_cidr
  host_prefix                  = var.cluster.host_prefix
  node_pool_version            = var.cluster.worker_version
  node_pool_channel            = var.cluster.worker_release_channel
  node_pools                   = local.node_pools
  tags                         = var.cluster.tags
}

module "entra" {
  count  = var.cluster.enable_external_auth ? 1 : 0
  source = "./modules/entra"

  cluster_name = var.cluster.name
  cluster_id   = module.cluster.cluster_id
  console_url  = coalesce(module.cluster.console_url, "")
  tenant_id    = module.identities.tenant_id
  key_vault_id = module.identities.key_vault_id

  lookup_bootstrap_admin         = contains(keys(var.oidc_web_redirects), "argocd") || anytrue([for redirect in values(var.oidc_web_redirects) : redirect.seed_bootstrap_admin])
  bootstrap_admin_user_object_id = var.aro.bootstrap_admin_user_object_id
  bootstrap_admin_email          = var.cluster.bootstrap_admin_email
  additional_web_redirect_uris = [
    for name, host in local.oidc_web_hosts : "https://${host}${var.oidc_web_redirects[name].path}"
  ]
  application_credentials = {
    for name, redirect in var.oidc_web_redirects : name => {
      secret_name                  = redirect.key_vault_secret_name
      oidc_email_claim             = redirect.oidc_email_claim
      bootstrap_admin_redirect_uri = redirect.seed_bootstrap_admin ? "https://${local.oidc_web_hosts[name]}${redirect.path}" : null
    } if var.cluster.enable_external_auth && redirect.key_vault_secret_name != null
  }
}
