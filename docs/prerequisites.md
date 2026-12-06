# Prerequisites

## Cluster

- A healthy OpenShift cluster with a reachable API, working ingress and DNS, and access to the Git sources, operator catalogs, and images used by the factory.
- A named Ansible inventory entry and a kubeconfig with permissions to install operators and create cluster-scoped resources. Terraform profiles use `terraform/clusters/<profile>/kubeconfig`. [Ansible cluster selection](../ansible/README.md#usage)
- The `oc` CLI and `ansible-playbook` available on the machine running the bootstrap.

For ARO with hosted control planes, obtain a temporary admin kubeconfig and
have a local Red Hat pull secret available for a fresh cluster. Ansible
configures operator image access first. External Secrets Operator then
delivers the OpenShift console credential from Key Vault.
[ARO cluster preparation](../terraform/modules/aro/README.md#prepare-the-cluster-for-ansible)

## Argo CD sign-in

Ansible installs Argo CD and configures direct OIDC. Supply a registered
callback, a client credential in an external secret store, and administrator
user or group claim values for the selected cluster. Bootstrap needs access
to the Red Hat operator catalog and starts External Secrets before Argo CD. The ARO
Terraform profile registers the callback on its Entra application and stores
the credential in Key Vault. Terraform looks up the bootstrap user's Entra
object ID and username. Ansible grants Argo CD admin access through the ID
token's `oid` claim and binds the username to OpenShift `cluster-admin`.
[Ansible bootstrap guide](../ansible/README.md#usage) · [ARO external authentication](https://learn.microsoft.com/en-us/azure/openshift/howto-configure-external-authentication#configure-authentication-and-authorization-in-openshift)

## Persistent volumes

Quay, Developer Hub, and Dev Spaces use persistent volume claims that rely on
the cluster's default StorageClass. ARO HCP supplies an Azure Disk CSI class by
default. Use `oc get storageclass` on the target cluster to verify the default.
[ARO HCP storage](https://learn.microsoft.com/en-us/azure/openshift/openshift-hosted-service-definition#storage)

## Object storage for Quay

ARO profiles provision Azure Blob Storage by default. Ansible waits for
External Secrets to generate Quay's configuration bundle before GitOps
deploys the registry. The Key Vault permissions belong to External Secrets.
Quay uses the storage account key from the synced bundle.
[Quay storage decision](decisions/0041-use-external-object-storage-for-quay.md)

Other profiles must supply external storage and pass its `quay_storage`
settings to Ansible for the same configuration bundle workflow.
[Quay instance guide](../components/quay/instance/README.md)

## cert-manager for GitLab

The GitLab Operator needs cert-manager for its admission webhook certificate.
Verify that cert-manager is ready before installing the GitLab Operator. The
public GitLab endpoint uses the OpenShift router's wildcard certificate.
[GitLab Operator prerequisites](https://docs.gitlab.com/operator/installation/#tls-certificates) · [GitLab ingress settings](../components/gitlab/instance/manifests/gitlab.yaml)

The repository's cert-manager component is disabled by default. For a fresh
cluster using GitLab, supply a working cert-manager installation or enable the
operator component in the cluster's GitOps configuration. Add a `ClusterIssuer`
for workloads that explicitly reference one.
[cert-manager component](../components/cert-manager/README.md)

```bash
oc get certmanager cluster
oc get deploy -n cert-manager
```

## Ansible

Dev Spaces installs the bootstrap dependencies for the workspace user with
Python 3.11 at startup. Run `ansible-playbook` directly in the terminal.
To run the installer again, select **Install Ansible** from **Tasks: Run Task**.
[Workspace devfile](../devfile.yaml)

On another control machine, install the requirements from the repository
root using a Python environment with pip. The `ansible` package includes
`kubernetes.core`.

```bash
python -m pip install -r ansible/requirements.txt
```
