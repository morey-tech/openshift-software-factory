---
status: accepted
date: 2026-12-06
---

# Hand off bootstrap resources to GitOps

## Context and Problem Statement

Ansible prepares OpenShift and starts Argo CD. The playbook also installed
External Secrets Operator (ESO) and waited for the Quay storage bundle.
ESO supplies the sign-in credentials during bootstrap. Quay starts after
Argo CD and can reconcile independently.
[Factory bootstrap contract](0035-define-the-software-factory-bootstrap-contract.md)

## Decision Drivers

* Keep the initial sign-in and GitOps seed usable on a fresh cluster.
* Give shared manifests a single owner once Argo CD begins reconciliation.
* Let Quay storage or operator failures surface in the Quay Application.
* Preserve a provider-neutral handoff without publishing credentials in Git.

## Considered Options

* Seed bootstrap prerequisites and hand shared resources to Argo CD.
* Manage the operator and its consumers through repeated bootstrap runs.
* Move the full secret store configuration into a per-cluster GitOps source.

## Decision Outcome

Ansible seeds the ESO installation from the shared manifests when the
Subscription is absent. The operators ApplicationSet then reconciles those
same resources. ESO's operator resources survive factory teardown so other
cluster consumers can keep using it.
[Argo CD resource retention](https://argo-cd.readthedocs.io/en/stable/user-guide/sync-options/#no-resource-deletion)

Ansible supplies the ESO runtime settings, the profile-specific workload
identity and shared store, and the OpenShift console ExternalSecret. The
standalone Argo CD Application reconciles the Argo CD OIDC ExternalSecret.
The pull secret, OpenShift admin binding, and Argo CD entry
points also stay in bootstrap because they depend on the prepared profile
or are needed to start and recover GitOps. The OpenShift GitOps operator and
shared Argo CD instance settings already reconcile from Git.
[OIDC credential ownership](0048-reconcile-the-argocd-oidc-external-secret.md)

Argo CD alone applies the Quay operator and instance, including the
ExternalSecret for storage. The infrastructure profile publishes the rendered
Quay storage YAML at `quay-storage-config` in the external secret backend.
An earlier sync wave delivers it before the registry is created, and bounded
sync retries allow time for OLM to install the Quay CRD.
[Quay storage decision](0041-use-external-object-storage-for-quay.md) ·
[Argo CD sync waves](https://argo-cd.readthedocs.io/en/stable/user-guide/sync-waves/)

### Consequences

* Bootstrap can finish while the Quay Application is still reconciling.
* The factory can use the same Quay manifests with a different storage backend.
* Changing Quay storage credentials requires updating the entry in the external backend.
* Per-cluster ESO settings remain part of the profile handoff.

### Confirmation

On a fresh cluster, verify Ansible waits for the shared store and ARO console
credential before seeding the GitOps Applications. Verify Argo CD adopts the
existing ESO Subscription, syncs its OIDC ExternalSecret, and waits for
Quay's ExternalSecret to reach `Ready=True` before creating the QuayRegistry.
After a factory teardown, verify the ESO Subscription remains and the Quay
Application is removed.

## Pros and Cons of the Options

### Seed bootstrap prerequisites and hand shared resources to Argo CD

* Shared installation manifests reconcile continuously after the first sync.
* The profile supplies identity parameters and secret values independently.

### Manage the operator and its consumers through repeated bootstrap runs

* A single playbook can wait for all initial dependencies.
* Each additional component couples its availability to bootstrap and needs a separate workflow for ongoing changes.

### Move the full secret store configuration into a per-cluster GitOps source

* The workload identity, store policy, and sign-in references could reconcile from a versioned source.
* This requires a reachable per-cluster source and a bootstrap or recovery path that can establish GitOps while ESO is unavailable.
