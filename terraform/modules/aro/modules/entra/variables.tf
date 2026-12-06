variable "cluster_name" {
  description = "ARO HCP cluster name. Used for the Entra app display name."
  type        = string
}

variable "cluster_id" {
  description = "Azure resource ID of the HCP cluster (parent of externalAuths)."
  type        = string
}

variable "console_url" {
  description = "OpenShift console URL from the HCP cluster (properties.console.url)."
  type        = string
}

variable "additional_web_redirect_uris" {
  description = "Additional Web callbacks registered on the cluster's Entra application."
  type        = list(string)
  default     = []
}

variable "lookup_bootstrap_admin" {
  description = "Resolve the Entra user for the initial OpenShift and Argo CD access grants."
  type        = bool
  default     = false
}

variable "bootstrap_admin_user_object_id" {
  description = "Entra user to seed as the initial administrator. Defaults to the Terraform caller's Entra user."
  type        = string
  default     = null
}

variable "tenant_id" {
  description = "Entra tenant ID for the OIDC issuer URL."
  type        = string
}

variable "key_vault_id" {
  description = "Customer Key Vault ID. Stores the OpenShift console client secret."
  type        = string
}

variable "external_auth_name" {
  description = "Name of the HCP externalAuths child resource."
  type        = string
  default     = "entra"
}

variable "app_display_name" {
  description = "Entra app registration display name. Defaults to <cluster_name>-auth."
  type        = string
  default     = null
  nullable    = true
}

variable "client_secret_key_vault_secret_name" {
  description = "Key Vault secret name for the Entra confidential client secret."
  type        = string
  default     = "entra-console-client-secret"

  validation {
    condition     = can(regex("^[0-9a-zA-Z-]{1,127}$", var.client_secret_key_vault_secret_name))
    error_message = "client_secret_key_vault_secret_name must be 1-127 alphanumeric characters or hyphens."
  }
}

variable "hcp_api_version" {
  description = "ARO HCP ARM API version for externalAuths."
  type        = string
  default     = "2026-06-30-preview"
}
