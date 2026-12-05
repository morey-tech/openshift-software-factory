cluster = {
  name               = "my-cluster"
  region             = "uksouth"
  version            = "4.22"
  worker_version     = "4.22.9"
  api_visibility     = "Public"
  ingress_visibility = "Public"

  worker_pools = {
    np-1 = {
      instance_type     = "Standard_D4s_v6"
      replicas          = 2
      availability_zone = "1"
    }
  }
}
