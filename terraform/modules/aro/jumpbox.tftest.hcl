mock_provider "azurerm" {
  mock_data "azurerm_client_config" {
    defaults = {
      tenant_id       = "00000000-0000-0000-0000-000000000001"
      client_id       = "00000000-0000-0000-0000-000000000002"
      object_id       = "00000000-0000-0000-0000-000000000003"
      subscription_id = "00000000-0000-0000-0000-000000000004"
    }
  }
}
mock_provider "azapi" {
  mock_resource "azapi_resource" {
    defaults = {
      output = {
        properties = {
          platform = {
            issuerUrl = "https://uksouth.oic.aro.azure.com/00000000-0000-0000-0000-000000000001/test"
          }
          api = {
            url = "https://api.test-cluster.3lzd.uksouth.aroapp-hcp.io:443"
          }
          console = {
            url = "https://console-openshift-console.apps.aro.test-cluster.3lzd.uksouth.aroapp-hcp.io"
          }
          dns = {
            baseDomain       = "3lzd.uksouth.aroapp-hcp.io"
            baseDomainPrefix = "test-cluster"
          }
        }
      }
    }
  }

  mock_data "azapi_resource_list" {
    defaults = {
      output = {
        enabled = [
          { name = "4.22.9", channelGroup = "stable" },
          { name = "4.22.10", channelGroup = "stable" },
        ]
      }
    }
  }
}
mock_provider "random" {}
mock_provider "azuread" {
  mock_data "azuread_client_config" {
    defaults = {
      tenant_id = "00000000-0000-0000-0000-000000000001"
      object_id = "00000000-0000-0000-0000-000000000002"
      client_id = "00000000-0000-0000-0000-000000000003"
    }
  }
}

variables {
  cluster = {
    name   = "test-cluster"
    region = "uksouth"
  }
  aro = {
    resource_group_name = "test-rg"
  }
}

run "jumpbox_off_by_default" {
  command = plan

  assert {
    condition     = length(module.jumpbox) == 0
    error_message = "Jump box module must be disabled by default."
  }
}

run "jumpbox_enabled" {
  command = plan

  variables {
    cluster = merge(var.cluster, {
      enable_bastion          = true
      bastion_ssh_source_cidr = "203.0.113.10/32"
      bastion_ssh_public_key  = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIB9ZPmSkVDQJ1HKpG4edUDTVSxf5OMQmRlk3uwkJ0zd/ test"
    })
  }

  assert {
    condition     = length(module.jumpbox) == 1
    error_message = "ARO must provision a jump box when the bastion is enabled."
  }

  assert {
    condition     = module.jumpbox[0].subnet_address_prefix == "10.0.2.0/28"
    error_message = "Jump subnet must be 10.0.2.0/28."
  }

  assert {
    condition     = module.jumpbox[0].vm_size == "Standard_D2s_v6"
    error_message = "Jump VM size must be Standard_D2s_v6."
  }

  assert {
    condition     = contains(module.jumpbox[0].nsg_ssh_source_prefixes, "203.0.113.10/32")
    error_message = "Jump NSG must allow SSH from the configured bastion CIDR."
  }
}

run "jumpbox_requires_source_prefix" {
  command = plan

  variables {
    cluster = merge(var.cluster, {
      enable_bastion         = true
      bastion_ssh_public_key = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIB9ZPmSkVDQJ1HKpG4edUDTVSxf5OMQmRlk3uwkJ0zd/ test"
    })
  }

  expect_failures = [
    terraform_data.jumpbox_prereqs[0],
  ]
}

run "jumpbox_requires_public_key" {
  command = plan

  variables {
    cluster = merge(var.cluster, {
      enable_bastion          = true
      bastion_ssh_source_cidr = "203.0.113.10/32"
    })
  }

  expect_failures = [
    terraform_data.jumpbox_prereqs[0],
  ]
}

run "entra_is_enabled_by_default" {
  command = plan

  assert {
    condition     = length(module.entra) == 1
    error_message = "Entra module must be enabled by default."
  }
}

run "entra_can_be_disabled" {
  command = plan

  variables {
    cluster = merge(var.cluster, { enable_external_auth = false })
  }

  assert {
    condition     = length(module.entra) == 0
    error_message = "enable_external_auth = false must skip the Entra module."
  }
}
