# ARO HCP provisioning and preparation

This module provisions one Azure Red Hat OpenShift cluster with hosted control
planes. Its internal modules provision networking, cluster operators'
managed identities, Key Vault, the hosted control plane and worker pools,
Entra authentication, and an optional jump box.

`cluster` describes common OpenShift settings, including release channels,
worker pools, bastion access, and external authentication. The module maps
those inputs to ARO channel groups, an Azure jump VM,
Entra, and Key Vault. The optional `aro` object adds Azure-specific details.
Both interfaces are defined in [variables.tf](variables.tf). The calling root
configures providers and the state backend. The software factory's
[ARO root](../../roots/aro/) passes in one cluster profile at a time.

Each cluster gets its own Key Vault and scoped identity for External Secrets.

The implementation is adapted from the upstream [ARO HCP validated pattern](https://github.com/rh-mobb/validated-pattern-aro-hcp/tree/2ef4e7baf982e1522bcc696f0bd747fa168f58b4).

## Provision an ARO cluster

Check the Azure subscription, permissions, region, and workstation tooling.
[Account prerequisites](docs/prerequisites/account.md)

Copy the example and set up the Azure tooling from the repository root.

```bash
mkdir terraform/clusters/my-cluster &&
  cp terraform/clusters/aro-public/{platform,terraform.tfvars} terraform/clusters/my-cluster/
make -C terraform setup
```

Set the cluster name, region, versions, and worker pools in the profile's
`terraform.tfvars`. Put optional Azure settings in that file's `aro` object.
If you change the VNet or subnet ranges, set compatible
`netapp_subnet_prefix` and `route_server_subnet_prefix` values inside `aro`.
[Cluster profiles](../../clusters/README.md)

```bash
make -C terraform cluster.my-cluster.versions
make -C terraform cluster.my-cluster.plan
```

The versions target queries Azure CLI for releases available in the profile's
region. Use a control-plane minor release and a supported worker patch release.
[Microsoft ARO HCP version guidance](https://learn.microsoft.com/en-us/azure/openshift/howto-create-custom-hosted-cluster#list-available-openshift-versions)

Review the plan for that profile before applying.
[Terraform drift guide](docs/guides/terraform-drift.md)

```bash
make -C terraform cluster.my-cluster.deploy
```

The `deploy` target runs the Terraform apply, generates the profile's
kubeconfig and bootstrap export, and prints the Ansible command. Use the
individual targets below to refresh those files after an earlier apply.

The External Secrets identity has Key Vault read access and trusts
`external-secrets-operator/external-secrets-sa`. The root exports the identity
and client IDs for consumers.

## Prepare the cluster for Ansible

The kubeconfig target writes a temporary admin credential to the profile's
`kubeconfig` file. Set `KUBECONFIG_PATH` before the command to use a different
path.

```bash
make -C terraform cluster.my-cluster.kubeconfig
export KUBECONFIG="$PWD/terraform/clusters/my-cluster/kubeconfig"
oc whoami
oc get clusterversion
```

The ARO root registers the factory Argo CD Route's `/auth/callback` on the
cluster's Entra app. After applying, export the Route host and non-secret OIDC
and secret store settings to the profile. The export also includes the
console credential reference. External Secrets uses the cluster's federated
identity to read the console password from `entra-console-client-secret`.
The Argo CD instance Application reconciles the ExternalSecret for the
dedicated `argocd-oidc` entry. With Azure
CLI user authentication, Terraform exports the signed-in user's Entra object
ID and username. Ansible matches the object ID against the ID token's `oid`
claim for Argo CD RBAC and assigns the username the OpenShift `cluster-admin`
role. Set `aro.bootstrap_admin_user_object_id` in the cluster profile to pin
the initial user across deployers or when using a service principal.
[Ansible bootstrap guide](../../../ansible/README.md#usage)

```bash
make -C terraform cluster.my-cluster.bootstrap-config
```

When external authentication is enabled, the ARO root also registers
`https://devspaces.<apps-domain>/oauth/callback` on the cluster's Entra app.
For each callback with a `key_vault_secret_name`, Terraform creates a
component-specific password and publishes the shared `clientId` and its
`clientSecret` as JSON. Argo CD reads `argocd-oidc`, and Dev Spaces reads
`devspaces-oidc`. Apply an existing ARO profile to publish `argocd-oidc`
before its updated ExternalSecret syncs.
[OIDC password ownership](../../../docs/decisions/0060-use-per-application-oidc-passwords.md)

The Dev Spaces callback sets `oidc_email_claim = "preferred_username"`
to publish an optional `emailClaim` override in its gateway credential.
[Dev Spaces OIDC claim decision](../../../docs/decisions/0061-configure-dev-spaces-oidc-email-claim.md)

GitLab registers its callback on the same Entra app and receives a separate
password. Its `gitlab-oidc` entry also supplies the issuer, callback, and
selected bootstrap user's identity. Set `cluster.bootstrap_admin_email`
when the Entra user has no directory email. The GitLab seed job uses the
contact address to create the named account and binds sign-in to the user's
Entra object ID.
[GitLab OIDC administrator](../../../docs/decisions/0062-seed-gitlab-oidc-administrator.md)

The ARO root writes Quay's Blob storage configuration and account key to the
`quay-storage-config` entry in the cluster vault. After bootstrap, Argo CD
applies the ExternalSecret that syncs the bundle. Protect the Terraform state
and any saved plan that contains credentials.
[Quay storage decision](../../../docs/decisions/0041-use-external-object-storage-for-quay.md)

On a fresh ARO HCP cluster, put the Red Hat pull secret in the profile's
`pull-secret.txt` or use the shared `terraform/pull-secret.txt`. Ansible
seeds `kube-system/additional-pull-secret` as needed before ESO starts. ESO
then syncs the OpenShift console credential from Key Vault. Once bootstrap
completes, the configured Entra user can sign in to OpenShift and Argo CD.
The standalone `pull-secret` target takes the file path through
`PULL_SECRET_PATH`. [ARO HCP additional pull secrets](https://learn.microsoft.com/en-us/azure/openshift/howto-add-pull-secrets)

For a private API, establish network and DNS access from the workstation
that runs cluster preparation and Ansible. The optional jump box uses
`jump-key` to generate a profile-local SSH key and `sshuttle.connect` to
access the VNet. Set `cluster.enable_bastion` and `cluster.bastion_ssh_source_cidr`
before planning the jump box.

Once the API and ingress are ready, continue with the
factory's Ansible playbook. Select the inventory host that matches the Terraform
profile ID. Ansible reads the profile's kubeconfig and `bootstrap.json` by default.
[Ansible bootstrap guide](../../../ansible/README.md)

## Retire a cluster

Select the profile to retire and review the destroy plan. Deleting the ARO
cluster also deletes its managed resource group and cluster DNS zones.
Terraform deletes the customer resource group, including the cluster's Key
Vault, separately. Check the live contents of both groups before teardown.
[Microsoft ARO HCP deletion guidance](https://learn.microsoft.com/en-us/azure/openshift/delete-hosted-control-planes-cluster)

```bash
TF_CLI_ARGS_plan=-destroy make -C terraform cluster.my-cluster.plan
make -C terraform cluster.my-cluster.destroy
```

The destroy target starts deletion immediately. It handles the hosted
control plane's last-node-pool restriction by letting Azure delete the final
pool with the cluster. [Teardown script](scripts/destroy.sh)

After Terraform completes teardown, Make removes the profile's kubeconfig,
bootstrap export and temporary export files, generated hosts snippet, and
saved `*.tfplan` files. The profile inputs and local pull secret are
available when you deploy the profile again.
