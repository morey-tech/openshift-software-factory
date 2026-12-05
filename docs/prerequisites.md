# Prerequisites

## Cluster

- A healthy OpenShift cluster with a reachable API, working ingress and DNS, and access to the Git sources, operator catalogs, and images used by the factory.
- A named Ansible inventory entry and a kubeconfig with permissions to install operators and create cluster-scoped resources. Terraform profiles use `terraform/clusters/<profile>/kubeconfig`. [Ansible cluster selection](../ansible/README.md#usage)
- The `oc` CLI and `ansible-playbook` available on the machine running the bootstrap.

For ARO with hosted control planes, follow the profile's cluster preparation
steps for temporary admin credentials and Red Hat operator image access.
[ARO cluster preparation](../terraform/modules/aro/README.md#prepare-the-cluster-for-ansible)

## Argo CD sign-in

The current Argo CD configuration uses Dex with OpenShift OAuth and seeds a
`cluster-admins` OpenShift Group containing `admin`. Clusters using that
connector need the appropriate OpenShift usernames in the Group.
[Argo CD admin group decision](decisions/0006-cluster-admins-group-for-argocd-rbac.md)

For ARO HCP with external Microsoft Entra ID, the factory still needs a direct
OIDC configuration for Argo CD. Map the Entra security group's object ID from
the token's `groups` claim to an Argo CD role. OpenShift administrator access
uses its own `ClusterRoleBinding` to an Entra group. [ARO external authentication](https://learn.microsoft.com/en-us/azure/openshift/howto-configure-external-authentication#configure-authentication-and-authorization-in-openshift) · [Red Hat GitOps authentication](https://docs.redhat.com/en/documentation/red_hat_openshift_gitops/1.20/html/access_control_and_user_management/configuring-sso-for-argo-cd-using-dex) · [Argo CD Entra configuration](https://argo-cd.readthedocs.io/en/stable/operator-manual/user-management/microsoft/)

## Persistent volumes

Quay, Developer Hub, and Dev Spaces use persistent volume claims that rely on
the cluster's default StorageClass. ARO HCP supplies an Azure Disk CSI class by
default. Use `oc get storageclass` on the target cluster to verify the default.
[ARO HCP storage](https://learn.microsoft.com/en-us/azure/openshift/openshift-hosted-service-definition#storage)

## Object storage for Quay

The current Quay manifest uses managed object storage. It needs an
`ObjectBucketClaim` provisioner such as NooBaa from OpenShift Data Foundation.
Before deploying Quay with this configuration, verify that the provisioner is
ready and the `objectbucketclaims.objectbucket.io` CRD is available.
[Quay registry manifest](../components/quay/instance/manifests/quayregistry.yaml)

Quay also supports cloud object storage backends such as Azure Blob Storage
and Amazon S3. When supplying external storage, configure Quay's object storage
component as unmanaged and provide its settings through `configBundleSecret`.
[Quay configuration bundle](https://docs.redhat.com/en/documentation/red_hat_quay/3.14/html-single/deploying_the_red_hat_quay_operator_on_openshift_container_platform/index) · [Supported storage backends](https://docs.redhat.com/en/documentation/red_hat_quay/3.16/html/configure_red_hat_quay/config-fields-required-intro)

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

Install the dependencies on the control machine.

```bash
pip install ansible kubernetes
ansible-galaxy collection install kubernetes.core
```
