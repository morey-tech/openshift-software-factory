# Cluster profiles

Copy the ARO example to provision a cluster.

```bash
mkdir terraform/clusters/my-cluster &&
  cp terraform/clusters/aro-public/{platform,terraform.tfvars} terraform/clusters/my-cluster/
```

- `platform` selects the provisioning module. The supported value is `aro`.
- `terraform.tfvars` holds all settings for the profile. The common
  `cluster` object covers the name, region, OpenShift versions and release
  channels, visibility, worker pools, bastion, and external authentication.
  Each platform module maps these inputs to its
  infrastructure and validates platform-specific values.
- Optional Azure settings such as explicit resource group names and
  additional subnet reservations go in an `aro` object in the same file.
  Use `aro.gitlab_redis_sku` to select a different
  [GitLab Redis SKU](../roots/README.md) for the profile.

Set `cluster.release_channel` for the control plane and
`cluster.worker_release_channel` for the workers. A worker pool can set its
own `release_channel`.

Use separate profiles and distinct cluster names for management, workload,
and replacement clusters. For example, `management`, `workload-blue`, and
`workload-green` can each be planned or upgraded independently.

The profile directory also holds local state, provider data, kubeconfig,
exported bootstrap settings, and optional jump box keys. Git ignores
operator profiles and generated artifacts.
Saved plans and state can contain credentials.

The `deploy` target applies the profile, writes `kubeconfig` and
`bootstrap.json` here, and prints the cluster-specific Ansible command.
After a successful ARO `destroy`, Make removes the kubeconfig, bootstrap
export and temporary export files, hosts snippet, and `*.tfplan` files from
this profile. Keep profile inputs and the Red Hat `pull-secret.txt` here for
the next deployment.

Every ARO profile provisions dedicated Blob storage for Quay and private
PostgreSQL, Redis, and Blob services for GitLab. Destroying the profile removes
these services and their data. With external authentication enabled, the ARO root
looks up the bootstrap user in Entra. The `bootstrap-config` target writes the
user's object ID for Argo CD RBAC and the username for OpenShift RBAC to
`bootstrap.json`.
[Ansible bootstrap guide](../../ansible/README.md#usage) · [Quay storage decision](../../docs/decisions/0041-use-external-object-storage-for-quay.md)

[Provision and prepare ARO](../modules/aro/README.md)
