mock_provider "azuread" {
  mock_data "azuread_client_config" {
    defaults = {
      tenant_id = "00000000-0000-0000-0000-000000000001"
      object_id = "00000000-0000-0000-0000-000000000002"
      client_id = "00000000-0000-0000-0000-000000000003"
    }
  }

  mock_data "azuread_user" {
    defaults = {
      user_principal_name = "bootstrap@example.com"
    }
  }
}
mock_provider "azurerm" {}
mock_provider "azapi" {}

variables {
  cluster_name = "test-cluster"
  cluster_id   = "/subscriptions/sub/resourceGroups/rg/providers/Microsoft.RedHatOpenShift/hcpOpenShiftClusters/test-cluster"
  console_url  = "https://console-openshift-console.apps.aro.test-cluster.3lzd.uksouth.aroapp-hcp.io"
  tenant_id    = "00000000-0000-0000-0000-000000000001"
  key_vault_id = "/subscriptions/sub/resourceGroups/rg/providers/Microsoft.KeyVault/vaults/kv"
}

run "registers_console_and_cli_callbacks" {
  command = plan

  assert {
    condition     = contains(azuread_application.this.owners, data.azuread_client_config.current.object_id)
    error_message = "Deployer must be Entra app owner or Graph leaves the app unmanageable."
  }

  assert {
    condition     = azuread_application.this.fallback_public_client_enabled == true
    error_message = "Entra app must allow public-client PKCE (oc-oidc)."
  }

  assert {
    condition     = contains(azuread_application.this.group_membership_claims, "SecurityGroup")
    error_message = "groupMembershipClaims must be SecurityGroup for OpenShift group claims."
  }

  assert {
    condition = toset(azuread_application.this.web[0].redirect_uris) == toset([
      "https://console-openshift-console.apps.aro.test-cluster.3lzd.uksouth.aroapp-hcp.io/auth/callback",
      "http://localhost:8000/",
    ])
    error_message = "Cluster identity must register only the console and CLI web callbacks."
  }

  assert {
    condition     = contains(azuread_application.this.public_client[0].redirect_uris, "http://localhost")
    error_message = "PKCE must register native http://localhost (any port)."
  }

  assert {
    condition     = azapi_resource.external_auth.type == "Microsoft.RedHatOpenShift/hcpOpenShiftClusters/externalAuths@2026-06-30-preview"
    error_message = "externalAuths AzAPI type must use 2026-06-30-preview."
  }

  assert {
    condition     = length(output.argocd_admin_group_ids) == 0
    error_message = "A console-only Entra configuration must have no Argo CD admin group."
  }
}

run "configures_argocd_callback_and_admin_group" {
  command = plan

  variables {
    create_argocd_admin_group = true
    additional_web_redirect_uris = [
      "https://software-factory-argocd-server-openshift-gitops.apps.aro.test-cluster.3lzd.uksouth.aroapp-hcp.io/auth/callback",
      "http://localhost:8000/",
    ]
  }

  assert {
    condition = toset(azuread_application.this.web[0].redirect_uris) == toset([
      "https://console-openshift-console.apps.aro.test-cluster.3lzd.uksouth.aroapp-hcp.io/auth/callback",
      "https://software-factory-argocd-server-openshift-gitops.apps.aro.test-cluster.3lzd.uksouth.aroapp-hcp.io/auth/callback",
      "http://localhost:8000/",
    ])
    error_message = "Application callbacks must augment the existing console and CLI redirects."
  }

  assert {
    condition = (
      azuread_group_without_members.argocd_admins[0].display_name == "test-cluster-argocd-admins" &&
      azuread_group_without_members.argocd_admins[0].security_enabled &&
      azuread_group_without_members.argocd_admins[0].prevent_duplicate_names &&
      contains(azuread_group_without_members.argocd_admins[0].owners, data.azuread_client_config.current.object_id)
    )
    error_message = "The cluster's Argo CD administration group must be a dedicated Entra security group owned by the deployer."
  }

  assert {
    condition = (
      azuread_group_member.bootstrap_admin[0].member_object_id == data.azuread_client_config.current.object_id &&
      output.bootstrap_admin_username == "bootstrap@example.com" &&
      output.console_secret_target_name == "entra-console-openshift-console"
    )
    error_message = "Use the deploying user for both Argo CD membership and the OpenShift bootstrap binding."
  }
}

run "uses_explicit_bootstrap_admin" {
  command = plan

  variables {
    create_argocd_admin_group      = true
    bootstrap_admin_user_object_id = "00000000-0000-0000-0000-000000000004"
  }

  assert {
    condition     = azuread_group_member.bootstrap_admin[0].member_object_id == var.bootstrap_admin_user_object_id
    error_message = "An explicitly selected Entra user must receive the bootstrap membership."
  }
}
