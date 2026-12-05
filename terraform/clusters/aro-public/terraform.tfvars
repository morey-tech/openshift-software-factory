cluster = {
  name                   = "my-cluster"
  region                 = "uksouth"
  version                = "4.22"
  worker_version         = "4.22.9"
  release_channel        = "stable"
  worker_release_channel = "stable"
  api_visibility         = "Public"
  ingress_visibility     = "Public"
  enable_bastion         = false
  enable_external_auth   = true
  # pull_secret_path = "/absolute/path/to/pull-secret.txt"

  worker_pools = {
    np-1 = {
      instance_type     = "Standard_D4s_v6"
      replicas          = 2
      availability_zone = "1"
    }
  }
}
