---
status: accepted
date: 2026-12-05
---

# Select Ansible targets by cluster profile

## Context and Problem Statement

Each OpenShift cluster has its own Terraform profile and lifecycle. Ansible
received the target through the shell's `KUBECONFIG` or the operator's default
kubeconfig. How should bootstrap and teardown select a particular cluster as
the number of clusters grows?

## Decision Drivers

* Bootstrap and tear down one named cluster per invocation.
* Reuse the kubeconfig path produced by the selected cluster's preparation workflow.
* Use the same playbooks for managed and self-managed OpenShift.
* Pass an explicit credential file to the Kubernetes client, including from Dev Spaces.

## Considered Options

* Select a named local inventory host and use its kubeconfig path.
* Set `KUBECONFIG` separately for each operation against a single inventory host.

## Decision Outcome

Use a named local host in the `openshift_clusters` inventory group. For a
Terraform-managed cluster, the hostname matches the profile ID and the default
credential path is `terraform/clusters/<profile>/kubeconfig`. A host entry can
set an explicit `cluster_kubeconfig` path for credentials produced elsewhere.

Both playbooks require the exact hostname via `--limit` and check that the file
is readable before contacting the cluster. Both pass that path explicitly to
the Kubernetes modules and remove inherited overrides for their API host,
context, and credentials. This supersedes the ambient kubeconfig selection in
[ADR-0005](0005-explicit-kubeconfig-for-ansible-k8s-modules.md).

### Consequences

* Ansible and Terraform use the same identifier for an independently managed cluster.
* Operators maintain one inventory entry per cluster and refresh credentials through the cluster's preparation workflow.
* Inventory contains paths to credential files, and the files are stored locally.

### Confirmation

Verify that bootstrap and teardown select the same host with `--limit nmorey`,
reject runs without an exact host selection, and report a missing kubeconfig
before any cluster task. Verify that a second profile resolves to its own path
and an inventory host can supply a different path.

## Pros and Cons of the Options

### Select a named local inventory host and use its kubeconfig path

* Good, because one profile name identifies both the operation and the credential file.
* Bad, because each cluster needs an inventory entry.

### Set `KUBECONFIG` separately for each operation against a single inventory host

* Good, because an operator can use any kubeconfig with the same inventory entry.
* Bad, because a stale shell setting can select a different cluster during bootstrap or teardown.
