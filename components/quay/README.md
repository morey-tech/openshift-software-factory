# Quay

Red Hat Quay — secure container image registry with built-in vulnerability scanning.

- `operator/` — Subscription and OperatorGroup for the Quay operator
- `instance/` — QuayRegistry CR with external object storage

ARO profiles provision a dedicated Azure Blob account and private container.
The shared External Secrets store delivers the configuration bundle to Quay.
[Quay instance configuration](instance/README.md)
