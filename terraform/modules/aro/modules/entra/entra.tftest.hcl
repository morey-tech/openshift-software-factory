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
      display_name        = "Factory Administrator"
      mail                = "directory@example.com"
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
    condition     = length(output.bootstrap_admin_user_ids) == 0
    error_message = "A console-only Entra configuration must have no Argo CD bootstrap administrator."
  }

  assert {
    condition     = length(azuread_application_password.oidc_client) == 0 && length(azurerm_key_vault_secret.oidc_client) == 0
    error_message = "A console-only Entra configuration must omit extra application credentials."
  }
}

run "configures_argocd_callback_and_bootstrap_user" {
  command = plan

  variables {
    lookup_bootstrap_admin = true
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
      one(output.bootstrap_admin_user_ids) == data.azuread_client_config.current.object_id &&
      output.bootstrap_admin_username == "bootstrap@example.com" &&
      output.console_secret_target_name == "entra-console-openshift-console"
    )
    error_message = "Use the deploying user for the Argo CD admin mapping and the OpenShift bootstrap binding."
  }
}

run "uses_explicit_bootstrap_admin" {
  command = plan

  variables {
    lookup_bootstrap_admin         = true
    bootstrap_admin_user_object_id = "00000000-0000-0000-0000-000000000004"
  }

  assert {
    condition     = one(output.bootstrap_admin_user_ids) == var.bootstrap_admin_user_object_id
    error_message = "Export the explicitly selected Entra user's object ID for Argo CD administration."
  }
}

run "provisions_independent_passwords_on_the_cluster_application" {
  command = apply

  variables {
    lookup_bootstrap_admin = true
    bootstrap_admin_email  = "gitlab-contact@example.com"
    application_credentials = {
      argocd = { secret_name = "argocd-oidc" }
      devspaces = {
        secret_name      = "devspaces-oidc"
        oidc_email_claim = "preferred_username"
      }
      gitlab = {
        secret_name                  = "gitlab-oidc"
        bootstrap_admin_redirect_uri = "https://gitlab.apps.aro.test-cluster.3lzd.uksouth.aroapp-hcp.io/users/auth/openid_connect/callback"
      }
    }
    additional_web_redirect_uris = [
      "https://software-factory-argocd-server-openshift-gitops.apps.aro.test-cluster.3lzd.uksouth.aroapp-hcp.io/auth/callback",
      "https://devspaces.apps.aro.test-cluster.3lzd.uksouth.aroapp-hcp.io/oauth/callback",
      "https://gitlab.apps.aro.test-cluster.3lzd.uksouth.aroapp-hcp.io/users/auth/openid_connect/callback",
    ]
  }

  override_resource {
    target = azuread_application.this
    values = {
      id        = "/applications/00000000-0000-0000-0000-000000000007"
      client_id = "00000000-0000-0000-0000-000000000005"
    }
  }

  assert {
    condition = toset(azuread_application.this.web[0].redirect_uris) == toset([
      "https://console-openshift-console.apps.aro.test-cluster.3lzd.uksouth.aroapp-hcp.io/auth/callback",
      "http://localhost:8000/",
      "https://software-factory-argocd-server-openshift-gitops.apps.aro.test-cluster.3lzd.uksouth.aroapp-hcp.io/auth/callback",
      "https://devspaces.apps.aro.test-cluster.3lzd.uksouth.aroapp-hcp.io/oauth/callback",
      "https://gitlab.apps.aro.test-cluster.3lzd.uksouth.aroapp-hcp.io/users/auth/openid_connect/callback",
    ])
    error_message = "Register the Dev Spaces and GitLab callbacks alongside the existing callbacks."
  }

  assert {
    condition     = tolist(azapi_resource.external_auth.body.properties.issuer.audiences) == tolist([azuread_application.this.client_id])
    error_message = "Factory applications must use the audience already accepted by OpenShift."
  }

  assert {
    condition = alltrue([
      for app, credential in var.application_credentials : (
        azuread_application_password.oidc_client[app].application_id == azuread_application.this.id &&
        azurerm_key_vault_secret.oidc_client[app].name == credential.secret_name &&
        azurerm_key_vault_secret.oidc_client[app].content_type == "application/json" &&
        jsondecode(azurerm_key_vault_secret.oidc_client[app].value).clientId == azuread_application.this.client_id &&
        jsondecode(azurerm_key_vault_secret.oidc_client[app].value).clientSecret == azuread_application_password.oidc_client[app].value &&
        try(jsondecode(azurerm_key_vault_secret.oidc_client[app].value).emailClaim, null) == credential.oidc_email_claim
      )
    ])
    error_message = "Publish each application's credentials and optional claim in its own Key Vault entry."
  }

  assert {
    condition = length(distinct(concat(
      [azuread_application_password.this.value],
      [for credential in azuread_application_password.oidc_client : credential.value],
    ))) == 4
    error_message = "The OpenShift console, Argo CD, Dev Spaces, and GitLab must each have a different password."
  }

  assert {
    condition = (
      jsondecode(azurerm_key_vault_secret.oidc_client["gitlab"].value).uidField == "oid" &&
      jsondecode(azurerm_key_vault_secret.oidc_client["gitlab"].value).issuer == output.issuer_url &&
      jsondecode(azurerm_key_vault_secret.oidc_client["gitlab"].value).redirectUri == var.application_credentials["gitlab"].bootstrap_admin_redirect_uri &&
      jsondecode(azurerm_key_vault_secret.oidc_client["gitlab"].value).bootstrapAdmin == jsonencode({
        externalUid = data.azuread_user.bootstrap_admin[0].object_id
        displayName = "Factory Administrator"
        email       = "gitlab-contact@example.com"
      })
    )
    error_message = "Pre-link the selected deployer's Entra object ID and use the profile contact email."
  }
}

run "rejects_a_key_vault_name_that_overlaps_the_console" {
  command = plan

  variables {
    application_credentials = {
      argocd = { secret_name = "Entra-Console-Client-Secret" }
    }
  }

  expect_failures = [var.application_credentials]
}
