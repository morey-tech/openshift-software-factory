---
status: accepted
date: 2026-12-06
---

# Reconcile the Argo CD OIDC ExternalSecret with GitOps

The backend key and credential ownership changed in
[ADR 0060](0060-use-per-application-oidc-passwords.md).

## Context and Problem Statement

Ansible configures direct OIDC using the cluster profile and seeds the
standalone Argo CD Application. The client credential lives in the
profile's external secret backend. The Argo CD application controller can
reconcile the Git source while browser sign-in is still coming online.
[Direct OIDC configuration](0040-bootstrap-argocd-with-direct-oidc.md) ·
[Argo CD architecture](https://argo-cd.readthedocs.io/en/stable/operator-manual/architecture/)

## Decision Drivers

* Give the ExternalSecret a single owner after bootstrap.
* Keep the backend credential out of Git and the bootstrap export.
* Reuse the existing credential entry across ARO profiles.
* Keep the initial reconciliation independent of signing in through OIDC.

## Considered Options

* Reconcile a shared ExternalSecret with a fixed backend key.
* Apply the ExternalSecret from Ansible using a profile-supplied key.
* Pass a configurable backend key through a per-profile GitOps source.

## Decision Outcome

The standalone `openshift-gitops-instance` Application reconciles the OIDC
ExternalSecret. Its `remoteRef.key` is the existing ARO vault entry name,
`entra-console-client-secret`. Each backend supplies its own credential
under that key. ESO writes the `clientSecret` in
`openshift-gitops/software-factory-argocd-oidc`. GitOps owns the
ExternalSecret's full reference, and ESO owns the generated Secret.

Ansible configures ESO and the shared store, applies the initial Argo CD
instance using the profile's OIDC settings, and seeds the standalone
Application. The controller can then reconcile the ExternalSecret. Browser
sign-in becomes available once ESO delivers the credential.

### Consequences

* ARO reuses the existing confidential client credential for both callbacks.
* A provider other than ARO publishes its Argo CD client credential under
  `entra-console-client-secret` in its own backend.
* Each profile still supplies its issuer, client ID, Route hostname, and
  administrator identities to Ansible.

### Confirmation

Bootstrap a fresh cluster and confirm the standalone Application creates the
ExternalSecret. Check that ESO reports it `Ready=True`, then verify an
authorized account can sign in. Verify that the root Application begins
reconciling independently of browser sign-in.

## Pros and Cons of the Options

### Reconcile a shared ExternalSecret with a fixed backend key

* GitOps can reconcile one shared manifest across profiles.
* Each backend needs to publish its credential at the agreed key.

### Apply the ExternalSecret from Ansible using a profile-supplied key

* An operator can use an arbitrary backend key.
* Changes to the reference require rerunning bootstrap.

### Pass a configurable backend key through a per-profile GitOps source

* The reference can vary and still reconcile continuously.
* The standalone Application needs a versioned configuration source for
  each profile.
