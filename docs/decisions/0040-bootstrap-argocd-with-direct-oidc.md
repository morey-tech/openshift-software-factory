---
status: accepted
date: 2026-12-05
---

# Bootstrap Argo CD with direct OIDC

## Context and Problem Statement

The factory used the OpenShift OAuth connector in Dex and created an OpenShift
Group and cluster-wide binding for administrators. ARO HCP uses external OIDC.
The factory needs a sign-in configuration that can be installed on a fresh
cluster and supplied by different identity providers.

## Decision Drivers

* Use the same bootstrap playbook across OpenShift platforms.
* Keep Argo CD administrator authorization scoped to Argo CD.
* Preserve per-cluster sign-in settings when the standalone Application syncs.
* Keep cleartext OIDC credentials out of version control and bootstrap logs.

## Considered Options

* Configure direct OIDC during Ansible bootstrap using a provider-neutral handoff.
* Publish the complete Argo CD configuration in a GitOps overlay for each cluster.

## Decision Outcome

Ansible installs External Secrets Operator first and configures a store and
ExternalSecret for the OIDC credential. The shared factory store accepts
references from the Argo CD and Quay namespaces. External Secrets reads the
configured backend and owns the Kubernetes Secret. After the Secret syncs,
Ansible configures Argo CD with the selected cluster's issuer, client, Route
hostname, and administrator policy. The standalone Application preserves the
OIDC configuration, RBAC policy and scopes, and Route hostname during sync.
This supersedes [ADR-0006](0006-cluster-admins-group-for-argocd-rbac.md).

For ARO HCP, the Terraform root registers the factory Argo CD callback on the
cluster's Entra application, following the upstream pattern. Terraform already
stores the client secret in Key Vault and grants a federated identity read
access. Terraform exports the bootstrap user's directory object ID for Argo CD.
The profile's `bootstrap-config` target exports separate `argocd_oidc` and
`secret_store` settings for Ansible. Other providers can supply their External
Secrets backend settings through inventory.
[ARO Argo CD administrator authorization](0045-authorize-argocd-administrators-with-entra-user-ids.md) ·
[Upstream ARO HCP GitOps guide](https://github.com/rh-mobb/validated-pattern-aro-hcp/blob/2ef4e7baf982e1522bcc696f0bd747fa168f58b4/docs/guides/gitops.md)

### Consequences

* Each cluster needs an OIDC application callback and administrator claim values.
* ARO registers both console and Argo CD callbacks on its Entra application. External Secrets refreshes both credentials from Key Vault.
* Factory teardown removes the factory ExternalSecrets and shared store. The cluster keeps the External Secrets installation for other consumers.
* Bootstrap owns the effective RBAC policy. Rerun bootstrap when the configured administrator identities or the shared base policy change.
* Ansible authentication to the Kubernetes API still uses the profile kubeconfig.

### Confirmation

Use a fresh profile to verify that Terraform registers the same callback host
that Ansible sets on the Argo CD Route. Sign in with an authorized account and
verify that its role persists after sync of the standalone Application. Verify
that another account lacks admin privileges and the Developer Hub local account
can still read application status. Check that the ExternalSecret reports
`Ready=True` and refreshes after a credential rotation.

## Pros and Cons of the Options

### Configure direct OIDC during Ansible bootstrap using a provider-neutral handoff

* Good, because an operator can bootstrap the cluster with its prepared identity settings and the shared manifests.
* Bad, because updating identity settings requires rerunning bootstrap for the selected cluster.

### Publish the complete Argo CD configuration in a GitOps overlay for each cluster

* Good, because GitOps can reconcile each cluster's declared identity settings continuously.
* Bad, because the cluster needs its overlay and credential delivery available at initial bootstrap.
