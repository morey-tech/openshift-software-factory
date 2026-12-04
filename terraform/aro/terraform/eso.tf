resource "azurerm_federated_identity_credential" "eso" {
  name      = "eso-external-secrets"
  parent_id = module.identities.eso_identity_id
  audience  = ["api://AzureADTokenExchange"]
  issuer    = module.cluster.oidc_issuer_url
  subject   = "system:serviceaccount:external-secrets-operator:external-secrets-sa"
}
