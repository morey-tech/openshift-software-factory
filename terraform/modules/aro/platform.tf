# Validate reserved CIDRs for sibling NetApp Files and Route Server subnets.
# Compare numeric IPv4 ranges for compatibility with Terraform 1.9.
locals {
  platform_cidrs = {
    vnet         = var.aro.address_prefix
    worker       = var.aro.subnet_prefix
    integ        = var.aro.vnet_integration_subnet_prefix
    jump         = var.aro.jump_subnet_prefix
    netapp       = var.aro.netapp_subnet_prefix
    route_server = var.aro.route_server_subnet_prefix
  }

  route_server_prefix_length = tonumber(split("/", var.aro.route_server_subnet_prefix)[1])

  platform_cidr_range = {
    for name, cidr in local.platform_cidrs : name => {
      start = (
        tonumber(split(".", cidrhost(cidr, 0))[0]) * 16777216 +
        tonumber(split(".", cidrhost(cidr, 0))[1]) * 65536 +
        tonumber(split(".", cidrhost(cidr, 0))[2]) * 256 +
        tonumber(split(".", cidrhost(cidr, 0))[3])
      )
      end = (
        tonumber(split(".", cidrhost(cidr, -1))[0]) * 16777216 +
        tonumber(split(".", cidrhost(cidr, -1))[1]) * 65536 +
        tonumber(split(".", cidrhost(cidr, -1))[2]) * 256 +
        tonumber(split(".", cidrhost(cidr, -1))[3])
      )
    }
  }
}

resource "terraform_data" "platform_cidrs" {
  lifecycle {
    precondition {
      condition = (
        local.platform_cidr_range.netapp.start >= local.platform_cidr_range.vnet.start &&
        local.platform_cidr_range.netapp.end <= local.platform_cidr_range.vnet.end
      )
      error_message = "netapp_subnet_prefix must be inside address_prefix (VNet CIDR)."
    }

    precondition {
      condition = !(
        local.platform_cidr_range.netapp.start <= local.platform_cidr_range.worker.end &&
        local.platform_cidr_range.worker.start <= local.platform_cidr_range.netapp.end
      )
      error_message = "netapp_subnet_prefix must not overlap the worker subnet (subnet_prefix)."
    }

    precondition {
      condition = !(
        local.platform_cidr_range.netapp.start <= local.platform_cidr_range.integ.end &&
        local.platform_cidr_range.integ.start <= local.platform_cidr_range.netapp.end
      )
      error_message = "netapp_subnet_prefix must not overlap the VNet integration subnet."
    }

    precondition {
      condition = !(
        local.platform_cidr_range.netapp.start <= local.platform_cidr_range.jump.end &&
        local.platform_cidr_range.jump.start <= local.platform_cidr_range.netapp.end
      )
      error_message = "netapp_subnet_prefix must not overlap jump_subnet_prefix (default 10.0.2.0/28)."
    }

    precondition {
      condition = (
        local.platform_cidr_range.route_server.start >= local.platform_cidr_range.vnet.start &&
        local.platform_cidr_range.route_server.end <= local.platform_cidr_range.vnet.end
      )
      error_message = "route_server_subnet_prefix must be inside address_prefix (VNet CIDR)."
    }

    precondition {
      condition = !(
        local.platform_cidr_range.route_server.start <= local.platform_cidr_range.worker.end &&
        local.platform_cidr_range.worker.start <= local.platform_cidr_range.route_server.end
      )
      error_message = "route_server_subnet_prefix must not overlap the worker subnet (subnet_prefix)."
    }

    precondition {
      condition = !(
        local.platform_cidr_range.route_server.start <= local.platform_cidr_range.integ.end &&
        local.platform_cidr_range.integ.start <= local.platform_cidr_range.route_server.end
      )
      error_message = "route_server_subnet_prefix must not overlap the VNet integration subnet."
    }

    precondition {
      condition = !(
        local.platform_cidr_range.route_server.start <= local.platform_cidr_range.jump.end &&
        local.platform_cidr_range.jump.start <= local.platform_cidr_range.route_server.end
      )
      error_message = "route_server_subnet_prefix must not overlap jump_subnet_prefix (default 10.0.2.0/28)."
    }

    precondition {
      condition = !(
        local.platform_cidr_range.route_server.start <= local.platform_cidr_range.netapp.end &&
        local.platform_cidr_range.netapp.start <= local.platform_cidr_range.route_server.end
      )
      error_message = "route_server_subnet_prefix must not overlap netapp_subnet_prefix (default 10.0.3.0/24)."
    }

    precondition {
      condition     = local.route_server_prefix_length <= 26
      error_message = "route_server_subnet_prefix must be /26 or larger (Azure Route Server minimum)."
    }
  }
}
