locals {
  quay_account_suffix = substr(sha256(lower("${module.aro.subscription_id}/${module.aro.resource_group_name}")), 0, 18)
}

resource "azurerm_storage_account" "quay" {
  name                            = "sfquay${local.quay_account_suffix}"
  resource_group_name             = module.aro.resource_group_name
  location                        = module.aro.location
  account_tier                    = "Standard"
  account_replication_type        = "LRS"
  access_tier                     = "Hot"
  https_traffic_only_enabled      = true
  min_tls_version                 = "TLS1_2"
  allow_nested_items_to_be_public = false
  shared_access_key_enabled       = true
  tags                            = try(var.cluster.tags, {})
}

resource "azurerm_storage_container" "quay" {
  name                  = "quay"
  storage_account_id    = azurerm_storage_account.quay.id
  container_access_type = "private"
}

resource "azurerm_key_vault_secret" "quay_storage_config" {
  name = "quay-storage-config"
  value = yamlencode({
    DISTRIBUTED_STORAGE_CONFIG = {
      registry = [
        "AzureStorage",
        {
          azure_account_name = azurerm_storage_account.quay.name
          azure_account_key  = azurerm_storage_account.quay.primary_access_key
          azure_container    = azurerm_storage_container.quay.name
          storage_path       = "/datastorage/registry"
        }
      ]
    }
    DISTRIBUTED_STORAGE_DEFAULT_LOCATIONS = []
    DISTRIBUTED_STORAGE_PREFERENCE        = ["registry"]
  })
  key_vault_id = module.aro.key_vault_id
  content_type = "application/yaml"

  depends_on = [module.aro]
}
