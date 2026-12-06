output "cluster_name" {
  value = var.cluster.name
}

output "resource_group_name" {
  value = module.network.resource_group_name
}

output "location" {
  value = module.network.location
}

output "subscription_id" {
  value = data.azurerm_client_config.current.subscription_id
}

output "subnet_id" {
  value = module.network.worker_subnet_id
}

output "vnet_integration_subnet_id" {
  value = module.network.vnet_integration_subnet_id
}

output "nsg_id" {
  value = module.network.nsg_id
}

output "vnet_id" {
  value = module.network.vnet_id
}

output "key_vault_name" {
  value = module.identities.key_vault_name
}

output "key_vault_id" {
  value = module.identities.key_vault_id
}

output "key_vault_uri" {
  value = module.identities.key_vault_uri
}

output "tenant_id" {
  value = module.identities.tenant_id
}

output "oidc_issuer_url" {
  description = "Cluster service account token issuer."
  value       = module.cluster.oidc_issuer_url
}

output "etcd_key_version" {
  value = module.identities.etcd_key_version
}

output "identity_ids" {
  description = "User-assigned identity resource IDs keyed by operator name."
  value       = module.identities.identity_ids
}

output "eso_identity_id" {
  description = "Resource ID of the External Secrets workload identity."
  value       = module.identities.eso_identity_id
}

output "eso_client_id" {
  description = "Client ID for the External Secrets service account annotation."
  value       = module.identities.eso_client_id
}

output "role_assignment_count" {
  value = module.identities.role_assignment_count
}

output "role_assignment_specs" {
  description = "Expected role assignment specs for testing."
  value       = module.identities.role_assignment_specs
}

output "cluster_id" {
  description = "Azure resource ID of the HCP cluster."
  value       = module.cluster.cluster_id
}

output "node_pool_ids" {
  description = "Azure resource IDs of HCP nodePools keyed by pool name."
  value       = module.cluster.node_pool_ids
}

output "node_pool_id" {
  description = "Azure resource ID of np-1 when present; otherwise the first pool."
  value       = module.cluster.node_pool_id
}

output "managed_resource_group_name" {
  description = "Managed resource group name for the HCP cluster."
  value       = module.cluster.managed_resource_group_name
}

output "api_url" {
  description = "Kubernetes API URL when reported by the HCP API."
  value       = module.cluster.api_url
}

output "console_url" {
  description = "OpenShift console URL when reported by the HCP API."
  value       = module.cluster.console_url
}

output "dns_base_domain" {
  description = "Service-assigned HCP DNS zone (properties.dns.baseDomain)."
  value       = module.cluster.dns_base_domain
}

output "dns_base_domain_prefix" {
  description = "DNS label for the cluster (properties.dns.baseDomainPrefix)."
  value       = module.cluster.dns_base_domain_prefix
}

output "entra_client_id" {
  description = "Entra application (client) ID when enable_external_auth is true."
  value       = var.cluster.enable_external_auth ? module.entra[0].client_id : null
}

output "entra_bootstrap_admin_user_ids" {
  description = "Entra user object IDs to authorize as Argo CD administrators."
  value       = var.cluster.enable_external_auth ? module.entra[0].bootstrap_admin_user_ids : []
}

output "entra_bootstrap_admin_username" {
  description = "Entra username to grant OpenShift cluster-admin during Ansible bootstrap."
  value       = var.cluster.enable_external_auth ? module.entra[0].bootstrap_admin_username : null
}

output "entra_console_secret_target_name" {
  description = "OpenShift Secret name for the Entra console credential."
  value       = var.cluster.enable_external_auth ? module.entra[0].console_secret_target_name : null
}

output "entra_issuer_url" {
  description = "OIDC issuer URL when enable_external_auth is true."
  value       = var.cluster.enable_external_auth ? module.entra[0].issuer_url : null
}

output "entra_client_secret_name" {
  description = "Key Vault secret name for the Entra confidential client secret. Value is never exported."
  value       = var.cluster.enable_external_auth ? module.entra[0].client_secret_key_vault_secret_name : null
}

output "entra_web_redirect_uris" {
  description = "Web redirect URIs Terraform registers on the Entra app."
  value       = var.cluster.enable_external_auth ? module.entra[0].web_redirect_uris : []
}

output "oidc_web_hosts" {
  description = "Cluster ingress hostnames registered for additional Entra Web callbacks."
  value       = local.oidc_web_hosts
}

output "cluster_version" {
  value = var.cluster.version
}

output "cluster_channel" {
  value = var.cluster.release_channel
}

output "node_pool_name" {
  description = "Convenience: np-1 if present, else the lexicographically first node_pools key."
  value       = contains(keys(local.node_pools), "np-1") ? "np-1" : sort(keys(local.node_pools))[0]
}

output "node_pool_version" {
  value = var.cluster.worker_version
}

output "node_pool_channel" {
  value = var.cluster.worker_release_channel
}

output "node_pools" {
  description = "Configured node pools (CLI-parity fields plus inherited version/channel)."
  value = {
    for name, p in local.node_pools : name => {
      vm_size           = p.vm_size
      replicas          = p.min_replicas != null ? null : p.replicas
      min_replicas      = p.min_replicas
      max_replicas      = p.max_replicas
      version           = coalesce(p.version, var.cluster.worker_version)
      channel           = coalesce(p.channel, var.cluster.worker_release_channel)
      availability_zone = p.availability_zone
      subnet_id         = p.subnet_id
      labels            = p.labels
      taints            = p.taints
    }
  }
}

output "api_visibility" {
  value = var.cluster.api_visibility
}

output "ingress_visibility" {
  value = var.cluster.ingress_visibility
}

output "jump_public_ip" {
  value = var.cluster.enable_bastion ? module.jumpbox[0].public_ip : null
}

output "jump_ssh_user" {
  value = var.cluster.enable_bastion ? module.jumpbox[0].ssh_user : null
}

output "jump_sshuttle_command" {
  value = var.cluster.enable_bastion ? module.jumpbox[0].sshuttle_command : null
}

output "vnet_name" {
  value = module.network.vnet_name
}

output "worker_subnet_name" {
  value = module.network.worker_subnet_name
}

output "worker_subnet_prefix" {
  value = module.network.worker_subnet_prefix
}

output "address_prefix" {
  value = module.network.address_prefix
}

output "jump_subnet_prefix" {
  description = "Subnet CIDR reserved for an Azure jump box."
  value       = var.aro.jump_subnet_prefix
}

output "netapp_subnet_prefix" {
  description = "Reserved Azure NetApp Files subnet CIDR."
  value       = var.aro.netapp_subnet_prefix
}

output "route_server_subnet_prefix" {
  description = "Reserved Azure Route Server subnet CIDR."
  value       = var.aro.route_server_subnet_prefix
}
