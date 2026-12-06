# Terraform cluster provisioning

Each cluster has its own profile and Terraform state. A management cluster uses
the same profile structure as a workload cluster. Provision another profile to
build a replacement cluster alongside an existing one. The shared Ansible
bootstrap accepts any prepared OpenShift cluster.
[Cluster lifecycle decision](../docs/decisions/0038-isolate-terraform-state-per-cluster.md) ·
[Software factory bootstrap contract](../docs/decisions/0035-define-the-software-factory-bootstrap-contract.md)

- [Cluster profiles](clusters/README.md) hold cluster settings and select a platform.
- [Platform roots](roots/README.md) configure backends and providers for
  the selected profile.
- [ARO module and operator guide](modules/aro/README.md) cover Azure Red Hat
  OpenShift with hosted control planes and preparing it for Ansible.

From the repository root, select a profile for each operation.

```bash
make -C terraform cluster.my-cluster.versions
make -C terraform cluster.my-cluster.plan
make -C terraform cluster.my-cluster.deploy
```

The `deploy` target applies the selected profile, writes its kubeconfig and
`bootstrap.json`, and prints the Ansible command to run next. Use `apply`
for infrastructure changes alone. After a successful ARO `destroy`, Make
removes the profile's generated access files and saved plans. The profile's
pull-secret file stays available for reuse.

The Makefile selects the platform root and uses the selected profile's
`infrastructure.tfstate` and `.terraform/` directory. Local state and saved
plans can contain credentials. Back up the state privately and use a single
checkout to manage each profile until a shared backend is configured.

Run local checks with `terraform fmt -check -recursive terraform` and
`make -C terraform test`.
