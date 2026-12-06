locals {
  gitlab_name_suffix = substr(sha256(lower("${module.aro.subscription_id}/${module.aro.resource_group_name}")), 0, 16)
  gitlab_name        = "sfgitlab-${local.gitlab_name_suffix}"
  gitlab_tags        = try(var.cluster.tags, {})

  gitlab_private_services = {
    postgres = {
      id    = azurerm_postgresql_flexible_server.gitlab.id
      group = "postgresqlServer"
      zone  = "privatelink.postgres.database.azure.com"
    }
    redis = {
      id    = azurerm_managed_redis.gitlab.id
      group = "redisEnterprise"
      zone  = "privatelink.redis.azure.net"
    }
    blob = {
      id    = azurerm_storage_account.gitlab.id
      group = "blob"
      zone  = "privatelink.blob.core.windows.net"
    }
  }
}

resource "random_password" "gitlab_postgres" {
  length = 32
}

# The Private Link endpoint below attaches the PostgreSQL DNS zone.
resource "azurerm_postgresql_flexible_server" "gitlab" {
  name                          = local.gitlab_name
  resource_group_name           = module.aro.resource_group_name
  location                      = module.aro.location
  version                       = "17"
  sku_name                      = "B_Standard_B2ms"
  storage_mb                    = 32768
  auto_grow_enabled             = true
  backup_retention_days         = 7
  administrator_login           = "gitlab"
  administrator_password        = random_password.gitlab_postgres.result
  public_network_access_enabled = false
  tags                          = local.gitlab_tags

  lifecycle {
    # Azure selects the availability zone at creation and reports it on refresh.
    ignore_changes = [zone]
  }
}

resource "azurerm_postgresql_flexible_server_configuration" "gitlab_extensions" {
  server_id = azurerm_postgresql_flexible_server.gitlab.id
  name      = "azure.extensions"
  value     = "AMCHECK,BTREE_GIST,PG_TRGM"
}

resource "azurerm_postgresql_flexible_server_database" "gitlab" {
  name      = "gitlabhq_production"
  server_id = azurerm_postgresql_flexible_server.gitlab.id
  charset   = "UTF8"
  collation = "en_US.utf8"
}

resource "azurerm_managed_redis" "gitlab" {
  name                  = local.gitlab_name
  resource_group_name   = module.aro.resource_group_name
  location              = module.aro.location
  sku_name              = coalesce(try(var.aro.gitlab_redis_sku, null), "Balanced_B1")
  public_network_access = "Disabled"
  tags                  = local.gitlab_tags

  default_database {
    access_keys_authentication_enabled = true
    client_protocol                    = "Encrypted"
    clustering_policy                  = "NoCluster"
    eviction_policy                    = "NoEviction"
  }
}

resource "azurerm_storage_account" "gitlab" {
  name                            = "sfgitlab${local.gitlab_name_suffix}"
  resource_group_name             = module.aro.resource_group_name
  location                        = module.aro.location
  account_tier                    = "Standard"
  account_replication_type        = "LRS"
  https_traffic_only_enabled      = true
  min_tls_version                 = "TLS1_2"
  allow_nested_items_to_be_public = false
  public_network_access_enabled   = false
  shared_access_key_enabled       = true
  tags                            = local.gitlab_tags
}

resource "azurerm_storage_container" "gitlab" {
  for_each = toset([
    "gitlab-artifacts",
    "gitlab-lfs",
    "gitlab-packages",
    "gitlab-uploads",
  ])

  name                  = each.key
  storage_account_id    = azurerm_storage_account.gitlab.id
  container_access_type = "private"
}

resource "azurerm_private_dns_zone" "gitlab" {
  for_each = local.gitlab_private_services

  name                = each.value.zone
  resource_group_name = module.aro.resource_group_name
  tags                = local.gitlab_tags
}

resource "azurerm_private_dns_zone_virtual_network_link" "gitlab" {
  for_each = local.gitlab_private_services

  name                  = "gitlab-${each.key}"
  resource_group_name   = module.aro.resource_group_name
  private_dns_zone_name = azurerm_private_dns_zone.gitlab[each.key].name
  virtual_network_id    = module.aro.vnet_id
  tags                  = local.gitlab_tags
}

resource "azurerm_private_endpoint" "gitlab" {
  for_each = local.gitlab_private_services

  name                = "gitlab-${each.key}"
  resource_group_name = module.aro.resource_group_name
  location            = module.aro.location
  subnet_id           = module.aro.subnet_id
  tags                = local.gitlab_tags

  private_service_connection {
    name                           = "gitlab-${each.key}"
    private_connection_resource_id = each.value.id
    subresource_names              = [each.value.group]
    is_manual_connection           = false
  }

  private_dns_zone_group {
    name                 = "default"
    private_dns_zone_ids = [azurerm_private_dns_zone.gitlab[each.key].id]
  }
}

resource "azurerm_key_vault_secret" "gitlab_services" {
  key_vault_id = module.aro.key_vault_id
  name         = "gitlab-services"
  content_type = "application/json"
  value = jsonencode({
    postgresHost     = azurerm_postgresql_flexible_server.gitlab.fqdn
    postgresUser     = azurerm_postgresql_flexible_server.gitlab.administrator_login
    postgresDatabase = azurerm_postgresql_flexible_server_database.gitlab.name
    postgresPassword = random_password.gitlab_postgres.result
    redisHost        = azurerm_managed_redis.gitlab.hostname
    redisPort        = tostring(azurerm_managed_redis.gitlab.default_database[0].port)
    redisPassword    = azurerm_managed_redis.gitlab.default_database[0].primary_access_key
    objectStorage = yamlencode({
      provider                   = "AzureRM"
      azure_storage_account_name = azurerm_storage_account.gitlab.name
      azure_storage_access_key   = azurerm_storage_account.gitlab.primary_access_key
    })
  })

  depends_on = [
    module.aro,
    azurerm_postgresql_flexible_server_configuration.gitlab_extensions,
    azurerm_private_dns_zone_virtual_network_link.gitlab,
    azurerm_private_endpoint.gitlab,
    azurerm_storage_container.gitlab,
  ]
}
