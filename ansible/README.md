# Ansible Bootstrap

This directory contains the Ansible playbooks used to bootstrap and tear down an OpenShift cluster running the Software Factory.

Ansible installs the factory's initial GitOps configuration on a prepared cluster.
For Azure Red Hat OpenShift with hosted control planes, complete the cluster
preparation first. [ARO HCP preparation](../terraform/modules/aro/README.md) · [Bootstrap contract](../docs/decisions/0035-define-the-software-factory-bootstrap-contract.md)

## Prerequisites

Before running either playbook, ensure:

1. **Cluster access** — provide a kubeconfig with bootstrap permissions for the selected cluster. Each inventory host runs locally and uses `terraform/clusters/<profile>/kubeconfig` by default. [Cluster profile selection](../docs/decisions/0039-select-ansible-targets-by-cluster-profile.md)
2. **Argo CD sign-in** — supply the selected cluster's OIDC application settings, external secret store settings, and the group claim values allowed to administer Argo CD.
3. **Cluster requirements** — review the Ansible dependencies and the prerequisites for the components you plan to deploy. [Cluster prerequisites](../docs/prerequisites.md)

## Usage

Use the Terraform profile ID as the inventory hostname. Add new hosts under
`openshift_clusters.hosts` in `inventory/hosts.yml`. For a cluster prepared
outside Terraform, set `cluster_kubeconfig` on its host entry to the absolute
path of its kubeconfig. Keep kubeconfig files outside Git.

For ARO, apply the profile with external authentication enabled. Terraform
registers the Argo CD callback on the cluster's Entra application and stores
its secret in the cluster's Key Vault. From the repository root, obtain a
kubeconfig, prepare Red Hat operator image access, and export the OIDC settings.

```bash
make -C terraform cluster.nmorey.kubeconfig
make -C terraform cluster.nmorey.pull-secret
make -C terraform cluster.nmorey.argocd-oidc
```

The OIDC target writes `terraform/clusters/nmorey/argocd-oidc.json` with the
issuer, client ID, Route hostname, Key Vault address, workload identity
settings, and secret name. Bootstrap installs External Secrets Operator first
and waits for it to sync the OIDC credential into `openshift-gitops` before
starting Argo CD. Use the Entra security group object ID for
`argocd_oidc_admin_groups`.

```bash
(cd ansible && K8S_AUTH_VERIFY_SSL=true ansible-playbook bootstrap.yaml --limit nmorey \
  -e '{"argocd_oidc_admin_groups":["YOUR_ENTRA_GROUP_OBJECT_ID"]}')
```

For other providers, register `https://<argocd-host>/auth/callback` with the
issuer, configure it to include the `groups` claim in ID tokens, and store
the client credential in a backend accessible to External Secrets. Set
`argocd_oidc` and `argocd_oidc_admin_groups` as inventory host variables or
provide them with `-e @<file>`. Use the backend's ESO `spec.provider` object
as `secret_store_provider` and the backend's key as `remote_secret_key`.
When the provider uses a Kubernetes service account, configure its reference
and supply any `service_account_annotations` needed for federation.
[External Secrets providers](https://external-secrets.io/latest/provider/aws-secrets-manager/)

```yaml
argocd_oidc:
  provider_name: Company SSO
  issuer: https://sso.example.com
  client_id: software-factory
  host: argocd.apps.example.com
  remote_secret_key: factory/argocd/oidc-client-secret
  secret_store_provider:
    aws:
      service: SecretsManager
      region: us-east-1
      auth:
        jwt:
          serviceAccountRef:
            name: external-secrets-sa
            namespace: external-secrets-operator
  service_account_annotations:
    eks.amazonaws.com/role-arn: arn:aws:iam::123456789012:role/factory-external-secrets
argocd_oidc_admin_groups:
  - factory-admins
```

Use `argocd_oidc.requested_scopes` or `argocd_oidc.requested_id_token_claims`
when the issuer needs additional scopes or explicit claim requests. External
Secrets refreshes the Argo CD Secret every hour. Rotate the credential in the
external store using the same key.

Both playbooks require an exact inventory hostname in `--limit` and a readable
kubeconfig before running cluster tasks. Set `K8S_AUTH_VERIFY_SSL=true` to
verify the API certificate with the trust from the kubeconfig.

To remove the factory installation from `nmorey`, run teardown from the
repository root.

```bash
(cd ansible && K8S_AUTH_VERIFY_SSL=true ansible-playbook teardown.yaml --limit nmorey)
```

Teardown waits for the targeted namespaces to terminate and removes the
factory OIDC store. External Secrets Operator remains available to the cluster.

## Contents

| File | Purpose |
|------|---------|
| `bootstrap.yaml` | Installs the GitOps operator, applies the ArgoCD instance and standalone Application, then applies the root `bootstrap` Application |
| `teardown.yaml` | Deletes the root Application (cascade), the standalone `openshift-gitops-instance` Application, project CSVs, and project namespaces in the correct order |
| `inventory/hosts.yml` | Lists cluster profiles and their kubeconfig locations |
| `tasks/select-cluster.yaml` | Verifies the selected profile and kubeconfig before either playbook contacts the cluster |
| `tasks/argocd-oidc.yaml` | Loads and validates the selected cluster's OIDC and secret store settings |
| `tasks/external-secrets.yaml` | Starts External Secrets Operator, configures the selected backend, and waits for the OIDC Secret |
