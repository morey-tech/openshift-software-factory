# Cluster profiles

Copy the ARO example to provision a cluster.

```bash
mkdir terraform/clusters/my-cluster &&
  cp terraform/clusters/aro-public/{platform,terraform.tfvars,aro.tfvars} terraform/clusters/my-cluster/
```

- `platform` selects the provisioning module. The supported value is `aro`.
- `terraform.tfvars` describes the cluster using common fields. Set the
  OpenShift name, region, control-plane and worker versions, visibility, and
  worker pools. Each platform supplies the valid region, version, instance
  type, and zone values for those fields.
- `aro.tfvars` is optional. It contains Azure resource naming, networking,
  channels, and access settings. Azure settings for a specific worker pool
  go in `aro.worker_pools` under the matching common pool name.

Use separate profiles and distinct cluster names for management, workload,
and replacement clusters. For example, `management`, `workload-blue`, and
`workload-green` can each be planned or upgraded independently.

The profile directory also holds local state, provider data, kubeconfig, and
optional jump box keys. Git ignores operator profiles and generated artifacts.
Saved plans and state can contain credentials.

[Provision and prepare ARO](../aro/README.md)
