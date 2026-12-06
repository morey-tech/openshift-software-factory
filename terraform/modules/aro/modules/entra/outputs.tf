output "client_id" {
  description = "Entra application (client) ID. Audience for HCP external authentication."
  value       = azuread_application.this.client_id
}

output "application_object_id" {
  description = "Entra application object ID."
  value       = azuread_application.this.object_id
}

output "bootstrap_admin_user_ids" {
  description = "Entra directory object ID of the bootstrap administrator, when configured."
  value       = data.azuread_user.bootstrap_admin[*].object_id
}

output "bootstrap_admin_username" {
  description = "Entra username that Ansible binds to OpenShift cluster-admin."
  value       = one(data.azuread_user.bootstrap_admin[*].user_principal_name)
}

output "console_secret_target_name" {
  description = "OpenShift Secret name expected by the external authentication provider."
  value       = "${var.external_auth_name}-console-openshift-console"
}

output "issuer_url" {
  description = "OIDC issuer URL for this tenant."
  value       = local.issuer_url
}

output "external_auth_id" {
  description = "Azure resource ID of the externalAuths child."
  value       = azapi_resource.external_auth.id
}

output "client_secret_key_vault_secret_name" {
  description = "Key Vault secret name holding the confidential client secret. Value is never exported."
  value       = azurerm_key_vault_secret.console_client.name
}

output "web_redirect_uris" {
  description = "Web redirect URIs registered on the Entra app."
  value       = local.web_redirect_uris
}

output "public_client_redirect_uris" {
  description = "Public-client redirect URIs (oc-oidc PKCE)."
  value       = local.public_client_redirect_uris
}

output "console_callback" {
  value = local.console_callback
}
