# Terraform roots

Each platform has a shared root under this directory. A root configures the
backend and providers and calls the reusable platform module. Make selects
one profile from [clusters](../clusters/README.md) and supplies that
profile's inputs, state path, and Terraform data directory.

- [`aro/`](aro/) calls the [ARO module](../modules/aro/README.md) for Azure
  Red Hat OpenShift with hosted control planes. It provisions a Blob backend
  for Quay and the database, cache, and storage for GitLab in each profile.

The ARO root's `gitlab.tf` adds a Burstable B2ms PostgreSQL 17 server with
32 GiB of initial storage, an Azure Managed Redis instance, and a
Standard LRS Blob account. Each has a private endpoint and a private DNS zone
linked to the cluster VNet. The subscription must have the
`Microsoft.DBforPostgreSQL` and `Microsoft.Cache` resource providers registered
and support both SKUs in the profile's region. GitLab's service settings are
published to the profile Key Vault as `gitlab-services`.
[Managed services for GitLab](../../docs/decisions/0050-provision-managed-services-for-gitlab.md)

Azure selects the PostgreSQL availability zone. Terraform accepts that
assignment on subsequent plans.

Redis defaults to `Balanced_B1`. If Azure reports `CacheCapacityUnavailable`,
set `aro.gitlab_redis_sku` in the profile's `terraform.tfvars` and replan the
same profile. Choose a SKU that supports non-clustered Redis. For example,
these settings request the next larger Balanced SKU in the profile's region.

```hcl
aro = {
  gitlab_redis_sku = "Balanced_B3"
}
```

Azure checks regional capacity when it creates the instance.
[Azure Managed Redis capacity troubleshooting](https://learn.microsoft.com/en-us/azure/redis/troubleshoot-insufficient-capacity)
