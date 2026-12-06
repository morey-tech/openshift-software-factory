# external-secrets — instance

Ansible configures the External Secrets operand and the shared
`software-factory-secrets` store for `openshift-gitops` and `quay-operator`.
Each service has its own ExternalSecret. External Secrets refreshes the
Argo CD OIDC credential and the Quay storage bundle hourly.

[External Secrets bootstrap tasks](../../../ansible/tasks/external-secrets.yaml)
