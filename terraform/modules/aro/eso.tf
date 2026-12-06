resource "azurerm_federated_identity_credential" "eso" {
  name                      = "eso-external-secrets"
  user_assigned_identity_id = module.identities.eso_identity_id
  audience                  = ["api://AzureADTokenExchange"]
  issuer                    = module.cluster.oidc_issuer_url
  subject                   = "system:serviceaccount:external-secrets-operator:external-secrets-sa"
}
