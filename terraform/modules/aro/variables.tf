variable "cluster" {
  description = "OpenShift cluster settings shared by provisioning profiles."
  nullable    = false
  type = object({
    name                         = string
    region                       = string
    version                      = optional(string, "4.22")
    worker_version               = optional(string, "4.22.9")
    release_channel              = optional(string, "stable")
    worker_release_channel       = optional(string, "stable")
    api_visibility               = optional(string, "Public")
    ingress_visibility           = optional(string, "Public")
    enable_external_auth         = optional(bool, true)
    pull_secret_path             = optional(string, "")
    enable_bastion               = optional(bool, false)
    bastion_ssh_source_cidr      = optional(string, "")
    bastion_ssh_public_key       = optional(string, "")
    bastion_ssh_private_key_path = optional(string, "clusters/default/jump")
    pod_cidr                     = optional(string, "10.128.0.0/14")
    service_cidr                 = optional(string, "172.30.0.0/16")
    host_prefix                  = optional(number, 23)
    tags                         = optional(map(string), {})
    worker_pools = optional(map(object({
      instance_type     = string
      replicas          = optional(number, 2)
      min_replicas      = optional(number)
      max_replicas      = optional(number)
      version           = optional(string)
      release_channel   = optional(string)
      availability_zone = optional(string)
      labels            = optional(map(string), {})
      taints = optional(list(object({
        key    = string
        value  = string
        effect = string
      })), [])
      tags = optional(map(string), {})
      })), {
      np-1 = {
        instance_type     = "Standard_D4s_v6"
        availability_zone = "1"
      }
    })
  })

  validation {
    condition     = contains(["Public", "Private"], var.cluster.api_visibility)
    error_message = "cluster.api_visibility must be Public or Private."
  }

  validation {
    condition     = contains(["Public", "Private", "Disabled"], var.cluster.ingress_visibility)
    error_message = "cluster.ingress_visibility must be Public, Private, or Disabled."
  }

  validation {
    condition     = trimspace(var.cluster.pull_secret_path) == "" || try(fileexists(var.cluster.pull_secret_path), false)
    error_message = "cluster.pull_secret_path must be an existing file or empty."
  }
}

variable "aro" {
  description = "Azure-specific networking, HCP, identity, and access settings."
  default     = {}
  nullable    = false
  type = object({
    resource_group_name               = optional(string)
    managed_resource_group_name       = optional(string)
    vnet_name                         = optional(string)
    subnet_name                       = optional(string)
    vnet_integration_subnet_name      = optional(string)
    nsg_name                          = optional(string)
    address_prefix                    = optional(string, "10.0.0.0/16")
    subnet_prefix                     = optional(string, "10.0.0.0/24")
    vnet_integration_subnet_prefix    = optional(string, "10.0.1.0/24")
    jump_subnet_prefix                = optional(string, "10.0.2.0/28")
    netapp_subnet_prefix              = optional(string, "10.0.3.0/24")
    route_server_subnet_prefix        = optional(string, "10.0.4.0/26")
    outbound_type                     = optional(string, "LoadBalancer")
    cluster_image_registry_state      = optional(string, "Enabled")
    vault_visibility                  = optional(string, "Public")
    pull_secret_key_vault_secret_name = optional(string, "redhat-pull-secret")

    worker_pools = optional(map(object({
      disk_size_gib             = optional(number)
      disk_storage_account_type = optional(string)
      disk_type                 = optional(string)
      disk_encryption_set       = optional(string)
      encryption_at_host        = optional(bool)
      subnet_id                 = optional(string)
      auto_repair               = optional(bool)
      node_drain_timeout        = optional(number)
    })), {})
  })

  validation {
    condition     = length(setsubtract(keys(var.aro.worker_pools), keys(var.cluster.worker_pools))) == 0
    error_message = "Each aro.worker_pools entry must refer to a pool in cluster.worker_pools."
  }

  validation {
    condition     = contains(["LoadBalancer", "UserDefinedRouting"], var.aro.outbound_type)
    error_message = "aro.outbound_type must be LoadBalancer or UserDefinedRouting."
  }

  validation {
    condition     = contains(["Enabled", "Disabled"], var.aro.cluster_image_registry_state)
    error_message = "aro.cluster_image_registry_state must be Enabled or Disabled."
  }

  validation {
    condition     = contains(["Public", "Private"], var.aro.vault_visibility)
    error_message = "aro.vault_visibility must be Public or Private."
  }

  validation {
    condition     = can(regex("^[0-9a-zA-Z-]{1,127}$", var.aro.pull_secret_key_vault_secret_name))
    error_message = "aro.pull_secret_key_vault_secret_name must be 1-127 alphanumeric characters or hyphens."
  }
}
variable "oidc_web_redirects" {
  description = "Additional Entra Web callbacks. Host labels are relative to the cluster's apps domain."
  type = map(object({
    host = string
    path = string
  }))
  default = {}
}
