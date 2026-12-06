# external-secrets — instance

Ansible configures the External Secrets operand and the shared
`software-factory-secrets` store for `openshift-gitops` and `quay-operator`.
ARO profiles with external authentication also allow `openshift-config` for
the console credential. Ansible applies the initial sign-in ExternalSecrets.
Argo CD manages the [Quay ExternalSecret](../../quay/instance/README.md).
External Secrets refreshes the credentials and Quay storage bundle hourly.

[External Secrets bootstrap tasks](../../../ansible/tasks/external-secrets.yaml)
