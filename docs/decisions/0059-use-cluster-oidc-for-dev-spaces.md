---
status: accepted
date: 2026-12-07
---

# Use the cluster's OIDC provider for Dev Spaces gateway sign-in

## Context and Problem Statement

ARO HCP profiles using direct OIDC authenticate to OpenShift through Microsoft
Entra. Dev Spaces detects the cluster issuer, but its gateway still needs a
client ID and password. On `nmorey`, the gateway's OAuth proxy detected the
issuer and exited while both client settings were empty.

## Decision Drivers

- Use the cluster identity provider for both gateway sign-in and workspace API access.
- Rotate the gateway password independently.
- Keep Dev Spaces authorization independent of Argo CD RBAC.
- Keep provider credentials out of Git and manage Dev Spaces through GitOps.
- Support clusters that use built-in OpenShift OAuth.
- Keep the credential references in the Dev Spaces manifests.

## Considered Options

- Reuse the console and Argo CD app with a separate gateway password.
- Register a separate Entra app for Dev Spaces.

## Decision Outcome

Reuse the cluster's Entra app for Dev Spaces. On ARO, Terraform registers the
Dev Spaces Route callback alongside the console and Argo CD callbacks and
creates a separate gateway password. The Dev Spaces tokens use the client ID
OpenShift already accepts. Terraform stores that ID and the gateway password
in the cluster Key Vault.
[Microsoft Entra authorization code flow](https://learn.microsoft.com/en-us/entra/identity-platform/v2-oauth2-auth-code-flow) · [ARO HCP external authentication](https://learn.microsoft.com/en-us/azure/openshift/howto-configure-external-authentication)

The factory's shared pattern for issuing and delivering application passwords
is recorded in [ADR 0060](0060-use-per-application-oidc-passwords.md).

External Secrets places the client ID and password in one namespaced Secret.
The CheCluster supplies both values to OAuth2 Proxy through Secret references
on the gateway container. The operator discovers the issuer from OpenShift
and determines the Route hostname. On clusters using built-in OpenShift
OAuth, the backend entry can be absent and the operator supplies the gateway
credentials.
[OAuth2 Proxy configuration](https://oauth2-proxy.github.io/oauth2-proxy/configuration/overview/) · [External Secrets deletion policy](https://external-secrets.io/latest/guides/ownership-deletion-policy/)

### Consequences

- The Dev Spaces gateway, console, and Argo CD share the client ID and
  app-level Entra policies. The gateway password can be rotated independently.
- Dev Spaces controls platform access through CheCluster authorization rules.
  OpenShift RBAC governs actions in workspace projects. Argo CD applies its
  own RBAC policy. [Red Hat Dev Spaces access controls](https://docs.redhat.com/en/documentation/red_hat_openshift_dev_spaces/3.29/secure-con_security_best_practices)
- Argo CD reconciles the same Dev Spaces manifests across profiles. Each
  profile supplies its own credentials through its secret backend.
- The gateway reads its environment variables at startup. Credential
  rotation requires restarting gateway pods after the Secret syncs.

### Confirmation

Verify that the existing console still authenticates, the Dev Spaces
ExternalSecret is ready, and the gateway becomes available. Sign in through
the Dev Spaces Route and launch a workspace to verify that the OpenShift API
accepts the gateway's token. Check that a user without Argo CD administrator
access receives only their permitted Dev Spaces and OpenShift access.

## Pros and Cons of the Options

### Reuse the cluster app with a separate gateway password

- The existing audience lets the OpenShift API accept tokens issued for the
  gateway. Terraform manages one app registration per cluster.
- Each password authenticates the same app, so Entra app assignment and
  app-level sign-in policy apply across components.

### Register a separate Entra app for Dev Spaces

- Entra can scope sign-in policy and application assignment to Dev Spaces.
- Terraform must provision a second app and service principal and configure
  OpenShift to accept its token audience.
