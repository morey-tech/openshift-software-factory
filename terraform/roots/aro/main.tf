module "aro" {
  source  = "../../modules/aro"
  cluster = merge(var.cluster, { for name, value in var.operator_inputs : name => value if value != null })
  aro     = var.aro

  oidc_web_redirects = {
    argocd = {
      host                  = "software-factory-argocd-server-openshift-gitops"
      path                  = "/auth/callback"
      key_vault_secret_name = "argocd-oidc"
    }
    devspaces = {
      host                  = "devspaces"
      path                  = "/oauth/callback"
      key_vault_secret_name = "devspaces-oidc"
      oidc_email_claim      = "preferred_username"
    }
    gitlab = {
      host                  = "gitlab"
      path                  = "/users/auth/openid_connect/callback"
      key_vault_secret_name = "gitlab-oidc"
      seed_bootstrap_admin  = true
    }
  }
}
