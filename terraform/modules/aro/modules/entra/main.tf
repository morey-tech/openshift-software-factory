# Entra identities and HCP external authentication. Ansible configures in-cluster access.

data "azuread_client_config" "current" {}

data "azuread_user" "bootstrap_admin" {
  count = var.lookup_bootstrap_admin ? 1 : 0

  object_id = coalesce(var.bootstrap_admin_user_object_id, data.azuread_client_config.current.object_id)
}

resource "azuread_application" "this" {
  display_name                   = local.app_display_name
  owners                         = [data.azuread_client_config.current.object_id]
  sign_in_audience               = "AzureADMyOrg"
  fallback_public_client_enabled = true
  group_membership_claims        = ["SecurityGroup"]

  api {
    requested_access_token_version = 2
  }

  web {
    redirect_uris = local.web_redirect_uris
  }

  public_client {
    redirect_uris = local.public_client_redirect_uris
  }

  optional_claims {
    access_token {
      name = "groups"
    }
    id_token {
      name = "groups"
    }
    saml2_token {
      name = "groups"
    }
  }

  lifecycle {
    precondition {
      condition     = length(var.console_url) > 0
      error_message = "The cluster must report its console URL before the Entra redirect URI can be registered."
    }
  }
}

resource "azuread_service_principal" "this" {
  client_id = azuread_application.this.client_id
  owners    = [data.azuread_client_config.current.object_id]
}

resource "azuread_application_password" "this" {
  application_id = azuread_application.this.id
  display_name   = "console"
}

resource "azurerm_key_vault_secret" "console_client" {
  name         = var.client_secret_key_vault_secret_name
  value        = azuread_application_password.this.value
  key_vault_id = var.key_vault_id
  content_type = "text/plain"
}

resource "azuread_application_password" "oidc_client" {
  for_each = var.application_credentials

  application_id = azuread_application.this.id
  display_name   = each.key
}

resource "azurerm_key_vault_secret" "oidc_client" {
  for_each = var.application_credentials

  name = each.value.secret_name
  value = jsonencode(merge(
    {
      clientId     = azuread_application.this.client_id
      clientSecret = azuread_application_password.oidc_client[each.key].value
    },
    each.value.oidc_email_claim == null ? {} : { emailClaim = each.value.oidc_email_claim },
    each.value.bootstrap_admin_redirect_uri == null ? {} : {
      issuer       = local.issuer_url
      redirectUri  = each.value.bootstrap_admin_redirect_uri
      providerName = "Microsoft Entra ID"
      uidField     = "oid"
      bootstrapAdmin = jsonencode({
        externalUid = one(data.azuread_user.bootstrap_admin[*].object_id)
        displayName = one(data.azuread_user.bootstrap_admin[*].display_name)
        email       = local.bootstrap_admin_email
      })
    },
  ))
  key_vault_id = var.key_vault_id
  content_type = "application/json"

  lifecycle {
    precondition {
      condition     = each.value.bootstrap_admin_redirect_uri == null || length(data.azuread_user.bootstrap_admin) == 1
      error_message = "An application that seeds an administrator must resolve an Entra bootstrap user."
    }
    precondition {
      condition     = each.value.bootstrap_admin_redirect_uri == null || can(regex("^[^@\\s]+@[^@\\s]+[.][^@\\s]+$", local.bootstrap_admin_email))
      error_message = "The Entra bootstrap user needs a contact email. Set cluster.bootstrap_admin_email in the profile if their directory email is missing."
    }
  }
}

resource "azapi_resource" "external_auth" {
  type                      = "Microsoft.RedHatOpenShift/hcpOpenShiftClusters/externalAuths@${var.hcp_api_version}"
  parent_id                 = var.cluster_id
  name                      = var.external_auth_name
  schema_validation_enabled = false

  body = {
    properties = {
      issuer = {
        url       = local.issuer_url
        audiences = [azuread_application.this.client_id]
      }
      claim = {
        mappings = {
          username = {
            claim        = "preferred_username"
            prefixPolicy = "NoPrefix"
          }
          groups = {
            claim = "groups"
          }
        }
      }
      clients = [
        {
          clientId = azuread_application.this.client_id
          component = {
            name                = "console"
            authClientNamespace = "openshift-console"
          }
          extraScopes = ["profile"]
          type        = "Confidential"
        },
        {
          clientId = azuread_application.this.client_id
          component = {
            name                = "cli"
            authClientNamespace = "openshift-console"
          }
          extraScopes = ["profile"]
          type        = "Public"
        },
      ]
    }
  }
}
