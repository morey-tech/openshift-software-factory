---
status: accepted
date: 2026-12-07
---

# Use the OpenShift username claim for Dev Spaces sessions on ARO

## Context and Problem Statement

The Dev Spaces gateway on `nmorey` requested `openid email profile` from
Microsoft Entra. The authorization code exchange succeeded, but OAuth2
Proxy returned HTTP 500 while creating the session because the ID token and
profile endpoint provided no email address. Microsoft Entra supplies
`email` only for accounts with an associated email address.
[Microsoft Entra OIDC scopes](https://learn.microsoft.com/en-us/entra/identity-platform/scopes-oidc)

## Decision Drivers

- Let Dev Spaces users sign in when Entra omits `email`.
- Keep provider-specific settings in the cluster profile's existing secret
  bundle.
- Keep workspace authorization with Dev Spaces and the OpenShift API.

## Considered Options

- Configure the proxy's session claim from the existing OIDC Secret.
- Require Entra accounts to supply an email address.

## Decision Outcome

The ARO root publishes `emailClaim: preferred_username` in the
`devspaces-oidc` bundle. The gateway uses it for
`OAUTH2_PROXY_OIDC_EMAIL_CLAIM`. OpenShift already maps this signed token
claim to the username on ARO. OAuth2 Proxy uses the claim to populate its
session. Dev Spaces and the OpenShift API enforce workspace permissions.
[OAuth2 Proxy OIDC settings](https://oauth2-proxy.github.io/oauth2-proxy/7.12.x/configuration/overview/) · [Entra ID token claims](https://learn.microsoft.com/en-us/entra/identity-platform/id-token-claims-reference)

### Consequences

- Other providers can supply an override or use OAuth2 Proxy's default
  `email` claim.
- Existing ARO clusters need an updated `devspaces-oidc` value and a
  gateway pod started after External Secrets syncs it.

### Confirmation

Verify that ESO supplies `emailClaim`, sign in through the Dev Spaces
Route, then launch a workspace under that user.

## Pros and Cons of the Options

### Configure the proxy claim through the existing Secret

- Handles accounts whose tokens omit `email`.
- Adds one provider-specific setting to the existing credential bundle.

### Require a directory email address

- Uses the proxy's default email claim.
- Requires the identity administrator to populate accounts used for Dev
  Spaces.
