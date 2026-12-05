locals {
  app_display_name = coalesce(var.app_display_name, "${var.cluster_name}-auth")
  issuer_url       = "https://login.microsoftonline.com/${var.tenant_id}/v2.0"

  console_callback = "${trimsuffix(var.console_url, "/")}/auth/callback"

  web_redirect_uris = distinct(concat(
    [local.console_callback, "http://localhost:8000/"],
    var.additional_web_redirect_uris,
  ))

  public_client_redirect_uris = ["http://localhost"]
}
