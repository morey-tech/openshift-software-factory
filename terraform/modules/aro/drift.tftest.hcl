# All providers are mocked: apply below creates only temporary test state.
mock_provider "azurerm" {
  mock_resource "azurerm_resource_group" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000004/resourceGroups/test-rg"
    }
  }
  mock_resource "azurerm_virtual_network" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000004/resourceGroups/test-rg/providers/Microsoft.Network/virtualNetworks/test-vnet"
    }
  }
  mock_resource "azurerm_subnet" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000004/resourceGroups/test-rg/providers/Microsoft.Network/virtualNetworks/test-vnet/subnets/worker"
    }
  }
  mock_resource "azurerm_network_security_group" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000004/resourceGroups/test-rg/providers/Microsoft.Network/networkSecurityGroups/test-nsg"
    }
  }
  mock_resource "azurerm_user_assigned_identity" {
    defaults = {
      id           = "/subscriptions/00000000-0000-0000-0000-000000000004/resourceGroups/test-rg/providers/Microsoft.ManagedIdentity/userAssignedIdentities/test-identity"
      principal_id = "00000000-0000-0000-0000-000000000005"
      client_id    = "00000000-0000-0000-0000-000000000006"
    }
  }
  mock_resource "azurerm_key_vault" {
    defaults = {
      id        = "/subscriptions/00000000-0000-0000-0000-000000000004/resourceGroups/test-rg/providers/Microsoft.KeyVault/vaults/test-vault"
      vault_uri = "https://test-vault.vault.azure.net/"
    }
  }
  mock_resource "azurerm_key_vault_key" {
    defaults = {
      id      = "https://test-vault.vault.azure.net/keys/etcd/00000000000000000000000000000007"
      version = "00000000000000000000000000000007"
    }
  }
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
      id = "/subscriptions/00000000-0000-0000-0000-000000000004/resourceGroups/test-rg/providers/Microsoft.RedHatOpenShift/hcpOpenShiftClusters/test-cluster"
      output = {
        properties = {
          api      = { url = "https://api.test.example:443", visibility = "Public" }
          console  = { url = "https://console.apps.test.example" }
          dns      = { baseDomain = "test.example", baseDomainPrefix = "test" }
          platform = { issuerUrl = "https://issuer.test.example" }
          # The managed resource exports the full properties object, whereas
          # the lookup below exports only endpoint fields. Keep these response
          # shapes different to catch invalid whole-object fallback logic.
          network           = { networkType = "OVNKubernetes", hostPrefix = 23 }
          provisioningState = "Succeeded"
          version           = { id = "4.20", channelGroup = "stable" }
        }
      }
    }
  }

  mock_data "azapi_resource" {
    defaults = {
      output = {
        properties = {
          api      = { url = "https://api.test.example:443" }
          console  = { url = "https://console.apps.test.example" }
          dns      = { baseDomain = "test.example", baseDomainPrefix = "test" }
          platform = { issuerUrl = "https://issuer.test.example" }
        }
      }
    }
  }

  mock_data "azapi_resource_list" {
    defaults = {
      output = {
        enabled = [
          { name = "4.20.45", channelGroup = "candidate" },
          { name = "4.20.46", channelGroup = "stable" },
          { name = "4.20.47", channelGroup = "fast" },
          { name = "4.21.42", channelGroup = "stable" },
        ]
      }
    }
  }
}

mock_provider "random" {}

mock_provider "azuread" {
  mock_data "azuread_user" {
    defaults = {
      user_principal_name = "bootstrap@example.com"
    }
  }

  mock_resource "azuread_application" {
    defaults = {
      id        = "/applications/00000000-0000-0000-0000-000000000008"
      object_id = "00000000-0000-0000-0000-000000000008"
      client_id = "00000000-0000-0000-0000-000000000009"
    }
  }
  mock_data "azuread_client_config" {
    defaults = {
      tenant_id = "00000000-0000-0000-0000-000000000001"
      object_id = "00000000-0000-0000-0000-000000000003"
      client_id = "00000000-0000-0000-0000-000000000002"
    }
  }
}

variables {
  oidc_web_redirects = {
    argocd = {
      host = "software-factory-argocd-server-openshift-gitops"
      path = "/auth/callback"
    }
  }

  cluster = {
    name           = "test-cluster"
    region         = "canadacentral"
    version        = "4.20"
    worker_version = "4.20.46"
    tags = {
      app-code      = "TEST-001"
      cost-center   = "123"
      owner         = "test-owner"
      service-phase = "lab"
    }
    worker_pools = {
      np-1 = {
        instance_type     = "Standard_D4s_v6"
        replicas          = 2
        availability_zone = "1"
        tags = {
          owner         = null
          service-phase = null
        }
      }
    }
  }
}

run "create_baseline" {
  command = apply

  # The initial lookup gets a 404 before creation. The resource's create
  # response must supply the endpoints instead.
  override_data {
    target = module.cluster.data.azapi_resource.cluster_metadata
    values = { output = null }
  }

  assert {
    condition     = output.console_url == "https://console.apps.test.example"
    error_message = "New clusters must get endpoints from the creation response."
  }

  assert {
    condition     = contains(output.entra_web_redirect_uris, "https://software-factory-argocd-server-openshift-gitops.apps.aro.test.test.example/auth/callback")
    error_message = "Register the Argo CD callback in the cluster's apps domain."
  }

  assert {
    condition     = output.entra_client_secret_name == "entra-console-client-secret"
    error_message = "Publish the Entra client credential under the backend key used by the Argo CD ExternalSecret."
  }

  assert {
    condition     = one(output.entra_bootstrap_admin_user_ids) == "00000000-0000-0000-0000-000000000003"
    error_message = "Export the directory object ID of the profile's Entra bootstrap administrator."
  }

  assert {
    condition = (
      output.entra_bootstrap_admin_username == "bootstrap@example.com" &&
      output.entra_console_secret_target_name == "entra-console-openshift-console"
    )
    error_message = "Export the Entra user and console Secret name used by Ansible."
  }

  assert {
    condition = (
      azurerm_federated_identity_credential.eso.user_assigned_identity_id == output.eso_identity_id &&
      azurerm_federated_identity_credential.eso.issuer == "https://issuer.test.example" &&
      azurerm_federated_identity_credential.eso.subject == "system:serviceaccount:external-secrets-operator:external-secrets-sa"
    )
    error_message = "External Secrets federation must trust the cluster's service account issuer and the upstream service account."
  }
}

run "baseline_is_stable" {
  command = plan
}

run "common_release_channels_map_to_aro_channel_groups" {
  command = plan

  variables {
    cluster = merge(var.cluster, {
      release_channel        = "candidate"
      worker_release_channel = "fast"
      worker_version         = "4.20.47"
      worker_pools = merge(var.cluster.worker_pools, {
        np-2 = {
          instance_type   = "Standard_D4s_v6"
          version         = "4.20.46"
          release_channel = "stable"
        }
      })
    })
  }

  assert {
    condition     = output.cluster_channel == "candidate" && output.node_pools["np-1"].channel == "fast" && output.node_pools["np-2"].channel == "stable"
    error_message = "ARO must map the common control-plane channel, worker channel, and per-pool override."
  }
}

run "control_plane_upgrade_keeps_authentication_inputs_known" {
  command = plan

  variables {
    cluster = merge(var.cluster, { version = "4.21" })
  }

  assert {
    condition     = output.oidc_issuer_url == "https://issuer.test.example"
    error_message = "A control-plane version change must preserve the known service account issuer."
  }

  assert {
    condition     = contains(output.entra_web_redirect_uris, "https://console.apps.test.example/auth/callback")
    error_message = "A control-plane version change must preserve known console redirect URIs."
  }

  assert {
    condition     = contains(output.entra_web_redirect_uris, "https://${output.oidc_web_hosts.argocd}/auth/callback")
    error_message = "A control-plane version change must preserve the known Argo CD redirect URI."
  }

  assert {
    condition     = output.node_pool_version == "4.20.46"
    error_message = "The control-plane-only update must leave workers on 4.20.46."
  }
}

run "reserved_netapp_subnet_cannot_overlap_worker_subnet" {
  command = plan

  variables {
    aro = { netapp_subnet_prefix = "10.0.0.0/25" }
  }

  expect_failures = [terraform_data.platform_cidrs]
}

run "reserved_route_server_subnet_cannot_overlap_netapp_subnet" {
  command = plan

  variables {
    aro = { route_server_subnet_prefix = "10.0.3.0/26" }
  }

  expect_failures = [terraform_data.platform_cidrs]
}
