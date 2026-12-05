# cert-manager — Instance

This folder is managed by the `operands` ApplicationSet.

## Contents

| File | Purpose |
|------|---------|
| `config.json` | Declares the `cert-manager` namespace and keeps the Application disabled |

## Notes

Add issuer manifests under `manifests/` before enabling this Application. The
cert-manager operator must be ready before Argo CD can sync issuer resources.
`ClusterIssuer` resources are cluster-scoped.
