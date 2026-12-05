# External Secrets

Synchronizes secrets from external secret management systems into OpenShift.
Ansible installs the operator and waits for the factory Argo CD OIDC client
secret before starting Argo CD. [Bootstrap guide](../../ansible/README.md)

- `operator/` — Subscription and OperatorGroup for the External Secrets operator
- `instance/` — per-cluster store and ExternalSecret configuration notes
