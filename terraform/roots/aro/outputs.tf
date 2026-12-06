# Expose cluster outputs and retain the existing ARO outputs for operator tools.
output "region" {
  value = module.aro.location
}

output "cluster_name" { value = module.aro.cluster_name }
output "resource_group_name" { value = module.aro.resource_group_name }
output "location" { value = module.aro.location }
output "subscription_id" { value = module.aro.subscription_id }
output "subnet_id" { value = module.aro.subnet_id }
output "vnet_integration_subnet_id" { value = module.aro.vnet_integration_subnet_id }
output "nsg_id" { value = module.aro.nsg_id }
output "vnet_id" { value = module.aro.vnet_id }
output "key_vault_name" { value = module.aro.key_vault_name }
output "key_vault_id" { value = module.aro.key_vault_id }
output "key_vault_uri" { value = module.aro.key_vault_uri }
output "tenant_id" { value = module.aro.tenant_id }
output "oidc_issuer_url" { value = module.aro.oidc_issuer_url }
output "etcd_key_version" { value = module.aro.etcd_key_version }
output "identity_ids" { value = module.aro.identity_ids }
output "eso_identity_id" { value = module.aro.eso_identity_id }
output "eso_client_id" { value = module.aro.eso_client_id }
output "role_assignment_count" { value = module.aro.role_assignment_count }
output "role_assignment_specs" { value = module.aro.role_assignment_specs }
output "cluster_id" { value = module.aro.cluster_id }
output "node_pool_ids" { value = module.aro.node_pool_ids }
output "node_pool_id" { value = module.aro.node_pool_id }
output "managed_resource_group_name" { value = module.aro.managed_resource_group_name }
output "api_url" { value = module.aro.api_url }
output "console_url" { value = module.aro.console_url }
output "dns_base_domain" { value = module.aro.dns_base_domain }
output "dns_base_domain_prefix" { value = module.aro.dns_base_domain_prefix }
output "entra_client_id" { value = module.aro.entra_client_id }
output "entra_issuer_url" { value = module.aro.entra_issuer_url }
output "entra_client_secret_name" { value = module.aro.entra_client_secret_name }
output "entra_console_secret_target_name" { value = module.aro.entra_console_secret_target_name }
output "entra_bootstrap_admin_username" { value = module.aro.entra_bootstrap_admin_username }
output "entra_web_redirect_uris" { value = module.aro.entra_web_redirect_uris }

output "argocd_oidc" {
  description = "Non-secret Argo CD OIDC settings and client secret name."
  value = contains(keys(module.aro.oidc_web_hosts), "argocd") ? {
    provider_name     = "Microsoft Entra ID"
    issuer            = module.aro.entra_issuer_url
    client_id         = module.aro.entra_client_id
    host              = module.aro.oidc_web_hosts.argocd
    rbac_scopes       = ["groups", "oid"]
    remote_secret_key = module.aro.entra_client_secret_name
  } : null
}

output "argocd_oidc_admin_users" {
  description = "Entra user object IDs to match against the Argo CD ID token's oid claim."
  value       = module.aro.entra_bootstrap_admin_user_ids
}

output "secret_store" {
  description = "Shared External Secrets provider and workload identity settings."
  value = {
    provider = {
      azurekv = {
        authType    = "WorkloadIdentity"
        tenantId    = module.aro.tenant_id
        vaultUrl    = module.aro.key_vault_uri
        useAzureSDK = true
        serviceAccountRef = {
          name      = "external-secrets-sa"
          namespace = "external-secrets-operator"
        }
      }
    }
    service_account_annotations = {
      "azure.workload.identity/client-id" = module.aro.eso_client_id
      "azure.workload.identity/tenant-id" = module.aro.tenant_id
    }
  }
}

output "quay_storage" {
  description = "Non-secret Quay storage settings and Key Vault secret name."
  value       = local.quay_storage
}

output "cluster_version" { value = module.aro.cluster_version }
output "cluster_channel" { value = module.aro.cluster_channel }
output "node_pool_name" { value = module.aro.node_pool_name }
output "node_pool_version" { value = module.aro.node_pool_version }
output "node_pool_channel" { value = module.aro.node_pool_channel }
output "node_pools" { value = module.aro.node_pools }
output "api_visibility" { value = module.aro.api_visibility }
output "ingress_visibility" { value = module.aro.ingress_visibility }
output "jump_public_ip" { value = module.aro.jump_public_ip }
output "jump_ssh_user" { value = module.aro.jump_ssh_user }
output "jump_sshuttle_command" { value = module.aro.jump_sshuttle_command }
output "vnet_name" { value = module.aro.vnet_name }
output "worker_subnet_name" { value = module.aro.worker_subnet_name }
output "worker_subnet_prefix" { value = module.aro.worker_subnet_prefix }
output "address_prefix" { value = module.aro.address_prefix }
output "jump_subnet_prefix" { value = module.aro.jump_subnet_prefix }
output "netapp_subnet_prefix" { value = module.aro.netapp_subnet_prefix }
output "route_server_subnet_prefix" { value = module.aro.route_server_subnet_prefix }
