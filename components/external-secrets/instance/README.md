# external-secrets — instance

Ansible configures the External Secrets operand and renders the cluster's
OIDC store and ExternalSecret from the profile settings. The store is scoped
to the `openshift-gitops` namespace. External Secrets owns the resulting
`software-factory-argocd-oidc` Secret and refreshes it hourly.

[External Secrets bootstrap tasks](../../../ansible/tasks/external-secrets.yaml)
