# Ansible Bootstrap

This directory contains the Ansible playbooks used to bootstrap and tear down an OpenShift cluster running the Software Factory.

Ansible installs the factory's initial GitOps configuration on a prepared cluster.
For Azure Red Hat OpenShift with hosted control planes, complete the cluster
preparation first. [ARO HCP preparation](../terraform/modules/aro/README.md) · [Bootstrap contract](../docs/decisions/0035-define-the-software-factory-bootstrap-contract.md)

## Prerequisites

Before running either playbook, ensure:

1. **Cluster access** — provide a kubeconfig with bootstrap permissions for the selected cluster. Each inventory host runs locally and uses `terraform/clusters/<profile>/kubeconfig` by default. [Cluster profile selection](../docs/decisions/0039-select-ansible-targets-by-cluster-profile.md)
2. **Cluster requirements** — review the Ansible dependencies and the prerequisites for the components you plan to deploy. [Cluster prerequisites](../docs/prerequisites.md)

## Usage

Use the Terraform profile ID as the inventory hostname. Add new hosts under
`openshift_clusters.hosts` in `inventory/hosts.yml`. For a cluster prepared
outside Terraform, set `cluster_kubeconfig` on its host entry to the absolute
path of its kubeconfig. Keep kubeconfig files outside Git.

From the repository root, request temporary ARO credentials for `nmorey` and
bootstrap the prepared cluster.

```bash
make -C terraform cluster.nmorey.kubeconfig
(cd ansible && K8S_AUTH_VERIFY_SSL=true ansible-playbook bootstrap.yaml --limit nmorey)
```

Both playbooks require an exact inventory hostname in `--limit` and a readable
kubeconfig before running cluster tasks. Set `K8S_AUTH_VERIFY_SSL=true` to
verify the API certificate with the trust from the kubeconfig.

To remove the factory installation from `nmorey`, run teardown from the
repository root.

```bash
(cd ansible && K8S_AUTH_VERIFY_SSL=true ansible-playbook teardown.yaml --limit nmorey)
```

Teardown waits for the targeted namespaces to terminate before exiting.

## Contents

| File | Purpose |
|------|---------|
| `bootstrap.yaml` | Installs the GitOps operator, applies the ArgoCD instance and standalone Application, then applies the root `bootstrap` Application |
| `teardown.yaml` | Deletes the root Application (cascade), the standalone `openshift-gitops-instance` Application, project CSVs, and project namespaces in the correct order |
| `inventory/hosts.yml` | Lists cluster profiles and their kubeconfig locations |
| `tasks/select-cluster.yaml` | Verifies the selected profile and kubeconfig before either playbook contacts the cluster |
