# External Secrets

Synchronizes secrets from external secret management systems into OpenShift.
Ansible seeds the installation and waits for the Argo CD OIDC credential and
ARO console credential. Argo CD takes over the operator installation and
reconciles the Quay storage ExternalSecret after bootstrap.
[Bootstrap guide](../../ansible/README.md)

- `operator/` — GitOps Application configuration, Subscription, and OperatorGroup
- `instance/` — per-cluster store and ExternalSecret configuration notes
