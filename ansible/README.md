# Ansible Bootstrap

This directory contains the Ansible playbooks used to bootstrap and tear down an OpenShift cluster running the Software Factory.

Ansible installs the factory's initial GitOps configuration on a prepared cluster.
For Azure Red Hat OpenShift with hosted control planes, complete the cluster
preparation first. [ARO HCP preparation](../terraform/modules/aro/README.md) · [Bootstrap contract](../docs/decisions/0035-define-the-software-factory-bootstrap-contract.md)

## Prerequisites

Before running either playbook, ensure:

1. **Cluster access** — use a kubeconfig authenticated to the target cluster. Set `KUBECONFIG` to select a file other than `~/.kube/config`. The bundled inventory runs the playbooks locally.
2. **Cluster requirements** — review the Ansible dependencies and the prerequisites for the components you plan to deploy. [Cluster prerequisites](../docs/prerequisites.md)

## Usage

From the repository root, bootstrap the factory on a prepared cluster.

```bash
cd ansible
ansible-playbook bootstrap.yaml
```

To remove an existing factory installation, run teardown from `ansible/`.

```bash
ansible-playbook teardown.yaml
```

Teardown waits for the targeted namespaces to terminate before exiting.

## Contents

| File | Purpose |
|------|---------|
| `bootstrap.yaml` | Installs the GitOps operator, applies the ArgoCD instance and standalone Application, then applies the root `bootstrap` Application |
| `teardown.yaml` | Deletes the root Application (cascade), the standalone `openshift-gitops-instance` Application, project CSVs, and project namespaces in the correct order |
