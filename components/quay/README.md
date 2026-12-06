# Quay

Red Hat Quay — secure container image registry with built-in vulnerability scanning.

- `operator/` — Subscription and OperatorGroup for the Quay operator
- `instance/` — QuayRegistry and the ExternalSecret for its storage configuration

ARO profiles provision a dedicated Azure Blob account and private container.
Argo CD reconciles both Quay Applications. The shared External Secrets store
delivers the configuration bundle to the registry.
[Quay instance configuration](instance/README.md)
