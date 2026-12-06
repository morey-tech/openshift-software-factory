{
  secret_store: .secret_store.value,
  argocd_oidc: .argocd_oidc.value,
  quay_storage: .quay_storage.value,
  aro_console_secret: {
    remote_secret_key: .entra_client_secret_name.value,
    target_name: $console_target
  }
}
| select(
    (.secret_store | type) == "object"
    and (.quay_storage | type) == "object"
  )
