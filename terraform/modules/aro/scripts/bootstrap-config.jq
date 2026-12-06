{
  secret_store: .secret_store.value,
  argocd_oidc: .argocd_oidc.value,
  argocd_oidc_admin_users: (.argocd_oidc_admin_users.value // []),
  quay_storage: .quay_storage.value,
  aro_openshift_admin_username: .entra_bootstrap_admin_username.value,
  aro_console_secret: {
    remote_secret_key: .entra_client_secret_name.value,
    target_name: .entra_console_secret_target_name.value
  }
}
| select(
    (.secret_store | type) == "object"
    and (.quay_storage | type) == "object"
    and (.argocd_oidc == null or (.argocd_oidc_admin_users | length) > 0)
  )
