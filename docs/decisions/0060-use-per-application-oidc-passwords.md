---
status: accepted
date: 2026-12-07
---

# Use a separate OIDC password for each factory application

## Context and Problem Statement

The OpenShift console, Argo CD, and Dev Spaces register callbacks on one Entra
app per ARO cluster. Argo CD originally consumed the console password.
Dev Spaces introduced a separate gateway password on the shared app.

## Decision Drivers

- Rotate a component's password independently.
- Keep the cluster's existing OIDC audience and application registration.
- Use the same Terraform and External Secrets pattern for factory components.

## Considered Options

- Allocate separate passwords on the shared app.
- Reuse one password for the shared app.
- Register separate Entra apps.

## Decision Outcome

Allocate separate passwords on the shared app. A factory callback can declare
a Key Vault entry name. Terraform uses that declaration to create a password
and publish a JSON object with the app's `clientId` and the component's
`clientSecret`. Argo CD consumes `argocd-oidc`, and Dev Spaces consumes
`devspaces-oidc`. The console keeps its own password and the
`entra-console-client-secret` entry expected by its ARO bootstrap.
[Microsoft Entra application passwords](https://learn.microsoft.com/en-us/graph/api/application-addpassword)

This updates the backend key in [ADR 0048](0048-reconcile-the-argocd-oidc-external-secret.md).
GitOps owns the Argo CD ExternalSecret and ESO updates its existing namespaced
Secret. For an upgrade, publish the new backend entry before syncing the
updated ExternalSecret. ARO profiles publish it through Terraform. Profiles
using another provider publish the equivalent JSON object in their backend.

### Consequences

- A password can be revoked or rotated for one component at a time.
- Entra app-level permissions, sign-in policies, and the token audience are
  shared across components.
- Existing Argo CD profiles need the `argocd-oidc` entry before switching
  their ExternalSecret to the new credential.

### Confirmation

Verify that Terraform plans separate passwords for Argo CD and Dev Spaces
and preserves the existing console credential. After GitOps sync, confirm
both ExternalSecrets are ready and test console, Argo CD, and Dev Spaces
sign-in.

## Pros and Cons of the Options

### Separate passwords on the shared app

- Each component can rotate its password independently.
- Every password authenticates the same Entra app.

### One password on the shared app

- Requires a single password.
- Rotation must be coordinated across all components that consume it.

### Separate Entra apps

- Each component can have its own Entra app policies and token audience.
- Requires more app registrations and accepted audiences.
