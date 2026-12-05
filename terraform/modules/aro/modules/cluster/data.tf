data "azurerm_client_config" "current" {}

# Read service-assigned endpoints independently of the managed cluster's update
# response. A version change makes that entire response unknown during planning.
# Construct the lookup ID from the resource group and name so the lookup does not
# depend on a pending cluster update. A missing cluster is expected on creation;
# outputs then fall back to the managed resource's response after it is created.
data "azapi_resource" "cluster_metadata" {
  type             = "Microsoft.RedHatOpenShift/hcpOpenShiftClusters@${local.hcp_api_version}"
  resource_id      = "${var.resource_group_id}/providers/Microsoft.RedHatOpenShift/hcpOpenShiftClusters/${var.cluster_name}"
  ignore_not_found = true

  response_export_values = [
    "properties.api.url",
    "properties.console.url",
    "properties.dns.baseDomain",
    "properties.dns.baseDomainPrefix",
    "properties.platform.issuerUrl",
  ]
}

locals {
  # Normalize individual values instead of choosing between whole responses:
  # the managed resource has the full properties object, while the lookup has
  # only the exported endpoint fields. Their nested object types differ.
  cluster_metadata = {
    api_url = try(
      data.azapi_resource.cluster_metadata.output.properties.api.url,
      azapi_resource.hcp_cluster.output.properties.api.url,
      null,
    )
    console_url = try(
      data.azapi_resource.cluster_metadata.output.properties.console.url,
      azapi_resource.hcp_cluster.output.properties.console.url,
      null,
    )
    oidc_issuer_url = try(
      data.azapi_resource.cluster_metadata.output.properties.platform.issuerUrl,
      azapi_resource.hcp_cluster.output.properties.platform.issuerUrl,
      null,
    )
    dns_base_domain = try(
      data.azapi_resource.cluster_metadata.output.properties.dns.baseDomain,
      azapi_resource.hcp_cluster.output.properties.dns.baseDomain,
      null,
    )
    dns_base_domain_prefix = try(
      data.azapi_resource.cluster_metadata.output.properties.dns.baseDomainPrefix,
      azapi_resource.hcp_cluster.output.properties.dns.baseDomainPrefix,
      null,
    )
  }
}
