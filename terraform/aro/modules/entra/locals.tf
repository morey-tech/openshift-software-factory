locals {
  app_display_name = coalesce(var.app_display_name, "${var.cluster_name}-auth")
  issuer_url       = "https://login.microsoftonline.com/${var.tenant_id}/v2.0"

  console_callback = "${trimsuffix(var.console_url, "/")}/auth/callback"

  web_redirect_uris = [local.console_callback, "http://localhost:8000/"]

  public_client_redirect_uris = ["http://localhost"]
}
