# Ansible Bootstrap

This directory contains the Ansible playbooks used to bootstrap and tear down an OpenShift cluster running the Software Factory.

Ansible installs the factory's initial GitOps configuration on a prepared cluster.
The bootstrap boundary is Argo CD's first sync. Ongoing factory changes are
reconciled by GitOps.
[Ansible bootstrap boundary](../docs/decisions/0049-limit-ansible-to-the-gitops-bootstrap.md)

For Azure Red Hat OpenShift with hosted control planes, complete the cluster
preparation first. [ARO HCP preparation](../terraform/modules/aro/README.md) · [Bootstrap contract](../docs/decisions/0035-define-the-software-factory-bootstrap-contract.md)

## Prerequisites

Before running either playbook, ensure:

1. **Cluster access** — provide a kubeconfig with bootstrap permissions for the selected cluster. Each inventory host runs locally and uses `terraform/clusters/<profile>/kubeconfig` by default. [Cluster profile selection](../docs/decisions/0039-select-ansible-targets-by-cluster-profile.md)
2. **Argo CD sign-in** — supply the selected cluster's OIDC application settings, external secret store settings, and the user or group claim values allowed to administer Argo CD.
3. **Cluster requirements** — review the Ansible dependencies and the prerequisites for the components you plan to deploy. [Cluster prerequisites](../docs/prerequisites.md)

## Usage

Use the Terraform profile ID as the inventory hostname. Add new hosts under
`openshift_clusters.hosts` in `inventory/hosts.yml`. For a cluster prepared
outside Terraform, set `cluster_kubeconfig` on its host entry to the absolute
path of its kubeconfig. Keep kubeconfig files outside Git.

For ARO, apply the profile with external authentication enabled. Terraform
registers the Argo CD callback on the cluster's Entra application, stores its
client secret in Key Vault. With Azure CLI user authentication, Terraform
looks up the signed-in user's object ID and username. Ansible matches the
object ID against the Entra ID token's `oid` claim for Argo CD and binds the
username to OpenShift `cluster-admin` using the temporary admin kubeconfig.
Set `aro.bootstrap_admin_user_object_id` to select a specific Entra user,
including for deployments using a service principal.
[ARO preparation guide](../terraform/modules/aro/README.md#prepare-the-cluster-for-ansible)

From the repository root, `make -C terraform cluster.nmorey.deploy` applies
the profile, obtains the temporary kubeconfig, exports the bootstrap
settings, and prints the playbook command. After an earlier apply, refresh
the kubeconfig and bootstrap export with the individual targets.

```bash
make -C terraform cluster.nmorey.kubeconfig
make -C terraform cluster.nmorey.bootstrap-config
```

Bootstrap first checks OpenShift's `ClusterVersion` with the selected
kubeconfig. The target release must have completed its rollout with
`Available=True` and `Progressing=False`. A stable cluster passes immediately.
While the version is settling, Ansible checks again every 30 seconds for
about two hours. If the check times out, it reports the versions and rollout
status so you can investigate and retry.
[Bootstrap readiness decision](../docs/decisions/0055-check-openshift-readiness-before-bootstrap.md)

Ansible reads `bootstrap.json` for the selected profile and verifies the ARO
API certificate by default. When the cluster needs
`kube-system/additional-pull-secret`, it uses the profile's `pull-secret.txt`
or the shared `terraform/pull-secret.txt`. An absolute `PULL_SECRET_PATH`
overrides those locations. Ansible starts External Secrets Operator (ESO)
and waits for the shared store and the ARO console credential. The
standalone Argo CD Application reconciles the OIDC ExternalSecret on its
first sync. Browser SSO becomes available after ESO delivers the credential.
[OIDC credential ownership](../docs/decisions/0048-reconcile-the-argocd-oidc-external-secret.md)

```bash
(cd ansible && ansible-playbook bootstrap.yaml --limit nmorey)
```

Bootstrap permits `openshift-devspaces` to use the shared secret store.
For an existing ARO cluster, apply the updated Terraform profile and rerun
this playbook once to grant that namespace access. Dev Spaces reads its OIDC
credentials through External Secrets.
[Dev Spaces OIDC setup](../components/dev-spaces/instance/README.md#gateway-sign-in)

For other providers, register `https://<argocd-host>/auth/callback` with the
issuer and publish the Argo CD credential as an `argocd-oidc` JSON entry
containing `clientId` and `clientSecret` in the backend accessible to
External Secrets. Set `secret_store`, `argocd_oidc`, and at least one of
`argocd_oidc_admin_users` or `argocd_oidc_admin_groups` as inventory host
variables or provide them with `-e @<file>`. Use the backend's ESO
`spec.provider` object as `secret_store.provider`. When the provider uses a Kubernetes
service account, configure its reference and supply any
`secret_store.service_account_annotations` needed for federation.
[External Secrets providers](https://external-secrets.io/latest/provider/aws-secrets-manager/)

```yaml
argocd_oidc:
  provider_name: Company SSO
  issuer: https://sso.example.com
  client_id: software-factory
  host: argocd.apps.example.com
secret_store:
  provider:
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

Use stable user claim values or dedicated group claim values in the admin
lists. Argo CD checks the token subject and the claims listed in
`argocd_oidc.rbac_scopes`, a list of claim names that defaults to `[groups]`. Configure the
issuer to emit the chosen claims. Use `argocd_oidc.requested_scopes` or
`argocd_oidc.requested_id_token_claims` when the issuer needs additional
OAuth scopes or explicit claim requests. External Secrets refreshes the
Argo CD Secret every hour. Rotate the credential in the external store using
the same key.

Every profile supplies external object storage for Quay. The Quay
Application reads the `quay-storage-config` entry in the shared secret
backend. ARO Terraform writes this entry with the Azure Blob configuration
and credentials. Other deployments supply their own storage configuration
under the same key. [Quay storage prerequisites](../docs/prerequisites.md#object-storage-for-quay)

Both playbooks require an exact inventory hostname in `--limit` and a readable
kubeconfig before running cluster tasks. Local modules use the selected
kubeconfig's current context and credentials. The module launcher removes
inherited Kubernetes authentication overrides. Set `K8S_AUTH_VERIFY_SSL`
to override certificate verification for either playbook.

To remove the factory installation from `nmorey`, run teardown from the
repository root.

```bash
(cd ansible && K8S_AUTH_VERIFY_SSL=true ansible-playbook teardown.yaml --limit nmorey)
```

Teardown waits for the targeted namespaces to terminate and removes the
factory secret store and the console ExternalSecret. The console Secret
survives teardown. Terraform owns the Blob container and account.

## Contents

| File | Purpose |
|------|---------|
| `bootstrap.yaml` | Installs the GitOps operator, applies the Argo CD instance and standalone Application, then applies the root `bootstrap` Application |
| `teardown.yaml` | Deletes the root Application (cascade), the standalone `openshift-gitops-instance` Application, project CSVs, and project namespaces in the correct order |
| `inventory/hosts.yml` | Lists cluster profiles and their kubeconfig locations |
| `profile-python.sh` | Runs local modules with the playbook's Python and clears inherited Kubernetes authentication overrides |
| `tasks/select-cluster.yaml` | Verifies the selected profile and kubeconfig before either playbook contacts the cluster |
| `tasks/cluster-prechecks.yaml` | Requires a stable OpenShift version before bootstrap makes changes |
| `tasks/bootstrap-config.yaml` | Loads the selected cluster's bootstrap metadata and validates its shared secret store |
| `tasks/argocd-oidc.yaml` | Validates the selected cluster's OIDC settings and administrator identities |
| `tasks/aro-preparation.yaml` | Grants the OpenShift administrator binding and seeds the ARO operator pull secret |
| `tasks/external-secrets.yaml` | Seeds External Secrets Operator, configures the shared store, and waits for the ARO console Secret |
