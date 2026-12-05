# Cluster profiles

Copy the ARO example to provision a cluster.

```bash
mkdir terraform/clusters/my-cluster &&
  cp terraform/clusters/aro-public/{platform,terraform.tfvars} terraform/clusters/my-cluster/
```

- `platform` selects the provisioning module. The supported value is `aro`.
- `terraform.tfvars` holds all settings for the profile. The common
  `cluster` object covers the name, region, OpenShift versions and release
  channels, visibility, worker pools, bastion, external authentication,
  and pull-secret file. Each platform module maps these inputs to its
  infrastructure and validates platform-specific values.
- Optional Azure settings such as explicit resource group names and
  additional subnet reservations go in an `aro` object in the same file.

Set `cluster.release_channel` for the control plane and
`cluster.worker_release_channel` for the workers. A worker pool can set its
own `release_channel`.

Use separate profiles and distinct cluster names for management, workload,
and replacement clusters. For example, `management`, `workload-blue`, and
`workload-green` can each be planned or upgraded independently.

The profile directory also holds local state, provider data, kubeconfig,
exported Argo CD OIDC settings, and optional jump box keys. Git ignores
operator profiles and generated artifacts.
Saved plans and state can contain credentials.

[Provision and prepare ARO](../modules/aro/README.md)
