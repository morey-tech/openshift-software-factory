---
status: accepted
date: 2026-12-06
---

# Limit Ansible to the GitOps bootstrap

## Context and Problem Statement

Ansible bridges a prepared OpenShift cluster to its first Argo CD sync.
Tasks added for the first installation can become a parallel management
path when they keep applying resources that GitOps could reconcile. The
factory needs a clear point at which GitOps takes over.
[Software factory bootstrap contract](0035-define-the-software-factory-bootstrap-contract.md)

## Decision Drivers

* Minimize the steps and dependencies required for Argo CD to start syncing.
* Give each long-lived resource one owner for changes, recovery, and drift.
* Let factory components converge as their dependencies become ready.
* Preserve the same bootstrap boundary across OpenShift platforms.

## Considered Options

* Use Ansible to seed the minimum configuration needed for Argo CD's first sync.
* Use Ansible to install and configure the factory before handing it to GitOps.

## Decision Outcome

Limit Ansible to the operations that make the first Argo CD sync possible.
Use the prepared cluster's API access to seed the OpenShift GitOps operator,
Argo CD instance, controller permissions, and entry-point Applications.
Supply repository access and trust during preparation where the source
requires them. Wait in Ansible only for dependencies that block
reconciliation, such as the operator APIs required to create the instance.
[Standalone instance lifecycle](0011-decouple-gitops-instance-from-bootstrap-cascade.md) ·
[Deployment handoff](0047-prepare-cluster-profiles-for-bootstrap-with-make.md)

Argo CD is the ongoing owner of factory configuration. Kubernetes operators
reconcile the workloads and Secrets produced by that configuration. Terraform
or the platform provisioning workflow owns infrastructure and the cluster
prerequisites it supplies, including external secret backends and identities.
Ansible can seed resources for Argo CD to adopt, using the same manifests
where possible. It can also re-establish the entry points during recovery.
Routine updates flow through the resource's declared owner.

For each task, ask whether Argo CD could reach its first sync while the task
or its dependency is unavailable. If it could, handle the resource in GitOps
or in platform provisioning according to its owner. Declare dependencies in
GitOps using health checks, sync waves, or retries as needed. The first sync
establishes the handoff. Factory readiness follows as the Applications
converge.

The Argo CD OIDC credential illustrates this boundary. The controller can
sync the ExternalSecret before browser sign-in is available. Quay follows
the same pattern for its storage bundle and registry.
[Argo CD OIDC ExternalSecret](0048-reconcile-the-argocd-oidc-external-secret.md) ·
[Quay storage](0041-use-external-object-storage-for-quay.md)

### Consequences

* Operators use Git and the Applications' sync and health status for ongoing
  changes and troubleshooting.
* Cluster-specific resources need a declared source for their settings.
  Secret references can be versioned while ESO retrieves the values.
* Recovery can recreate the GitOps seed from the prepared profile and
  repository.

### Confirmation

On a fresh prepared cluster, verify the entry-point Applications sync while
a downstream dependency such as the OIDC credential is still pending.
Restore the dependency and verify the affected Application converges
without another bootstrap run. Change a factory manifest in Git and verify
Argo CD reconciles it. Verify that recovery seeding preserves resources
already under GitOps ownership.

## Pros and Cons of the Options

### Use Ansible to seed the minimum configuration needed for Argo CD's first sync

* Keeps the first sync independent of downstream factory readiness.
* Requires each Application to declare how it waits for its dependencies.

### Use Ansible to install and configure the factory before handing it to GitOps

* Gives the operator a single initial run with ordered component checks.
* Couples bootstrap success to component availability and increases the
  number of resources that need an ownership handoff.

## More Information

The current playbook still seeds ESO and configures its workload identity,
the shared store, and the ARO console credential before Argo CD. It also
configures the profile's Argo CD sign-in settings and binds the ARO
operator's administrative identity in OpenShift. Use this decision to
review those tasks. Profile-specific resources need a
declarative source or a platform owner when they move. The recovery path
needs to remain available while GitOps and sign-in services are coming up.
[Current ESO handoff](0046-hand-off-bootstrap-resources-to-gitops.md) ·
[ARO cluster preparation](0042-prepare-aro-clusters-during-bootstrap.md)
