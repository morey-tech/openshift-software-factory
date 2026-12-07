# Terraform roots

Each platform has a shared root under this directory. A root configures the
backend and providers and calls the reusable platform module. Make selects
one profile from [clusters](../clusters/README.md) and supplies that
profile's inputs, state path, and Terraform data directory.

- [`aro/`](aro/) calls the [ARO module](../modules/aro/README.md) for Azure
  Red Hat OpenShift with hosted control planes. It provisions a Blob backend
  for Quay and the database and object storage for GitLab in each profile.

The ARO root's `gitlab.tf` adds a Burstable B2ms PostgreSQL 17 server with
32 GiB of initial storage and a Standard LRS Blob account. Each has a private
endpoint and a private DNS zone linked to the cluster VNet. The subscription
needs the `Microsoft.DBforPostgreSQL` resource provider registered and
service capacity in the profile's region. GitLab's PostgreSQL and Blob
settings are published to the profile Key Vault as `gitlab-services`.
[Managed services for GitLab](../../docs/decisions/0050-provision-managed-services-for-gitlab.md)

Azure selects the PostgreSQL availability zone. Terraform accepts that
assignment on subsequent plans.

Argo CD deploys GitLab's Valkey service on OpenShift.
[Valkey decision and Canada Central capacity checks](../../docs/decisions/0051-run-gitlab-valkey-on-openshift.md)
