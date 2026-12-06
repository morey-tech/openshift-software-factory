# External Secrets

Synchronizes secrets from external secret management systems into OpenShift.
Ansible installs the operator and waits for Argo CD's OIDC credential and
Quay's external storage bundle before starting GitOps. [Bootstrap guide](../../ansible/README.md)

- `operator/` — Subscription and OperatorGroup for the External Secrets operator
- `instance/` — per-cluster store and ExternalSecret configuration notes
