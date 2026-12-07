# external-secrets — instance

Ansible configures the External Secrets operand and the shared
`software-factory-secrets` store for `openshift-gitops`, `quay-operator`,
`gitlab-system`, and `openshift-devspaces`.
It waits for a ready admission webhook endpoint before creating the store.
ARO profiles with external authentication also allow `openshift-config` for
the console credential. Ansible applies the ARO console ExternalSecret.
Argo CD manages the ExternalSecrets for its own OIDC credential, Quay
storage, GitLab PostgreSQL and Blob settings, and the Dev Spaces OIDC client.
External Secrets refreshes these credentials and settings hourly.
[Argo CD instance](../../openshift-gitops/instance/README.md) · [Quay instance](../../quay/instance/README.md) · [GitLab instance](../../gitlab/instance/README.md) · [Dev Spaces instance](../../dev-spaces/instance/README.md)

[External Secrets bootstrap tasks](../../../ansible/tasks/external-secrets.yaml)
