# ARO HCP cluster preparation

Provision Azure Red Hat OpenShift with hosted control planes and prepare it
for the software factory. This configuration is adapted from the
[ARO HCP validated pattern at revision 2ef4e7b](https://github.com/rh-mobb/validated-pattern-aro-hcp/tree/2ef4e7baf982e1522bcc696f0bd747fa168f58b4).
Ansible installs the factory GitOps configuration after preparation.
[Bootstrap contract](../../docs/decisions/0035-define-the-software-factory-bootstrap-contract.md)

## What this directory contains

- `terraform/` contains the root module, provider lockfile, External Secrets
  federation, and reserved subnet CIDR validation.
- `modules/` contains Azure networking, ARO HCP and its worker pools, managed
  identities for HCP and External Secrets, Key Vault, Entra cluster
  authentication, and an optional jump box.
- `clusters/public/` contains an example with public API and ingress and two
  workers. Copy it to create a local profile.
- `scripts/` and the Makefiles support provisioning, obtaining API credentials,
  preparing cluster login and pull access, and validating the configuration.

## Provision the cluster

Review Azure account access, permissions, and workstation tools. If `az aro hcp`
is unavailable, install the unified extension with `az extension add --name aro`
before running `make setup`.
[Account prerequisites](docs/prerequisites/account.md)

Run from the repository root:

```bash
cp -r terraform/aro/clusters/public terraform/aro/clusters/my-cluster
make -C terraform/aro setup
```

Edit `terraform/aro/clusters/my-cluster/terraform.tfvars`. Set the cluster
name, Azure region, available versions, and worker capacity for the deployment.
If you change the VNet or subnet ranges, set `netapp_subnet_prefix` and
`route_server_subnet_prefix` to unused ranges inside the VNet. Terraform checks
these reservations during planning.

```bash
make -C terraform/aro cluster.my-cluster.versions
make -C terraform/aro cluster.my-cluster.plan
```

The External Secrets workload identity has Key Vault read access and trusts
`external-secrets-operator/external-secrets-sa`. The root module exports the
identity and client IDs for consumers. On an upstream deployment, Terraform
uses the existing addresses for those resources and the CIDR validation record.

Review any proposed deletion of the upstream BGP Cloud Connector federation
and any removal of GitOps or OpenShift AI callbacks from the Entra app.
[Terraform drift guide](docs/guides/terraform-drift.md)

```bash
make -C terraform/aro cluster.my-cluster.apply
```

Terraform stores state per profile at
`clusters/my-cluster/infrastructure.tfstate`. The state, local profile values,
kubeconfigs, and pull credentials are local artifacts ignored by Git.

## Prepare the cluster for Ansible

From the repository root, set a separate kubeconfig path for ARO:

```bash
export KUBECONFIG_PATH="$HOME/.kube/aro-config"
make -C terraform/aro cluster.my-cluster.kubeconfig
export KUBECONFIG="$KUBECONFIG_PATH"
oc whoami
oc get clusterversion
```

For the Terraform-managed Entra app, the following target installs the console
client secret from Key Vault. The `external-auth` target also supports
configuring Kubernetes administrator access for Entra users or groups.

```bash
make -C terraform/aro cluster.my-cluster.console-secret
```

Provide Red Hat operator image pull access if the cluster still needs it.
The target seeds `kube-system/additional-pull-secret` when it is absent:

```bash
PULL_SECRET_PATH=/absolute/path/to/pull-secret.txt \
  make -C terraform/aro cluster.my-cluster.pull-secret
```

You can omit `PULL_SECRET_PATH` at preparation time if Terraform already stored
that credential in Key Vault. To store it during provisioning, set
`pull_secret_path` in the profile. Relative paths resolve from
`terraform/aro/terraform/`.

Once the API, ingress, and operator pull access are ready, continue with the
factory's Ansible playbook. Check that its Argo CD configuration supports the
cluster's authentication mode first. ARO HCP with external OIDC requires an
alternative to the factory's current OpenShift OAuth and Group configuration.
[Ansible bootstrap guide](../../ansible/README.md)

## Local validation

```bash
terraform fmt -check -recursive terraform/aro
make -C terraform/aro test
```

The test target initializes Terraform providers and runs mocked Terraform
tests. It also runs shell tests when Bats is available.
