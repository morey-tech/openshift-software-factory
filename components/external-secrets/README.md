# External Secrets

Synchronizes secrets from external secret management systems into OpenShift.
Ansible seeds the installation, configures the shared store, and waits for
the ARO console credential. Argo CD takes over the operator installation and
reconciles the Argo CD OIDC and Quay storage ExternalSecrets.
[Bootstrap guide](../../ansible/README.md)

- `operator/` — GitOps Application configuration, Subscription, and OperatorGroup
- `instance/` — per-cluster store and ExternalSecret configuration notes
