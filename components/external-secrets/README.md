# External Secrets

Synchronizes secrets from external secret management systems into OpenShift.
Ansible installs the operator and waits for the Argo CD OIDC credential, Quay
storage bundle, and ARO console credential before starting GitOps. [Bootstrap guide](../../ansible/README.md)

- `operator/` — Subscription and OperatorGroup for the External Secrets operator
- `instance/` — per-cluster store and ExternalSecret configuration notes
