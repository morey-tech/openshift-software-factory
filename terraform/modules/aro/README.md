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
make -C terraform cluster.my-cluster.apply
```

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
console credential reference and the settings for Quay's dedicated Azure
Blob container. During bootstrap, External Secrets uses the cluster's
federated identity to read the client credential from Key Vault. Terraform
creates `<cluster-name>-argocd-admins` alongside the Entra app. With Azure
CLI user authentication, Terraform adds the signed-in user to the group.
Ansible uses the exported group ID for Argo CD RBAC and assigns the
exported Entra username the OpenShift `cluster-admin` role. For service
principal deployments, set `aro.bootstrap_admin_user_object_id` in the
cluster profile to select the initial user.
[Ansible bootstrap guide](../../../ansible/README.md#usage)

```bash
make -C terraform cluster.my-cluster.bootstrap-config
```

The Blob account key is stored in the cluster vault and delivered by the same
External Secrets identity. Protect the Terraform state and any saved plan that
contains credentials. [Quay storage decision](../../../docs/decisions/0041-use-external-object-storage-for-quay.md)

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
