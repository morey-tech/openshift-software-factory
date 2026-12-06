---
status: accepted
date: 2026-12-05
---

# Use external object storage for Quay

## Context and Problem Statement

The factory needs persistent object storage for Quay on public cloud,
on-premises, and air-gapped OpenShift. The original Quay setup used an
`ObjectBucketClaim` satisfied by OpenShift Data Foundation (ODF) with NooBaa.
Should each factory cluster run its own object storage, or should cluster
preparation supply a backend outside the cluster?
[Software factory bootstrap contract](0035-define-the-software-factory-bootstrap-contract.md)

## Decision Drivers

* Use the same Quay manifest and bootstrap workflow across deployment environments.
* Reuse established storage services and keep storage operations separate from factory cluster operations.
* Support a backend reachable entirely within an air-gapped site.
* Keep provider-specific connection and credential settings in the profile handoff.
* Supply the configuration bundle before Argo CD deploys Quay.

## Considered Options

* Use object storage operated outside the factory's OpenShift cluster.
* Deploy object storage in every factory cluster with ODF and NooBaa, and let the Quay Operator request a bucket.

## Decision Outcome

Use an object store outside the factory's OpenShift cluster. Prefer the
managed object storage service in a public cloud, such as Azure Blob Storage
on ARO or Amazon S3 on AWS. On-premises and air-gapped sites can use a local
S3-compatible service, such as NetApp ONTAP S3. Pure Storage FlashBlade is
another local S3 option to evaluate against the deployed Quay version. An
air-gapped deployment keeps the storage endpoint, authentication, and TLS
trust inside the site's network boundary.
[Red Hat Quay storage backends](https://docs.redhat.com/en/documentation/red_hat_quay/3.11/html/configure_red_hat_quay/config-fields-intro) · [Pure Storage FlashBlade S3 guide](https://support-be.purestorage.com/bundle/flashblade_storage_professional_fbsp_12062024/raw/resource/enus/flashblade_storage_professional_fbsp_12062024.pdf#page=10)

External object storage is a portability requirement. A prepared site must
supply a Quay-compatible backend, a bucket or container, a reachable endpoint,
TLS trust, and a credential reference. We expect these services to be broadly
available across the target environments. This lets the factory use the
provider's storage capabilities and avoids operating a storage stack in each
cluster. The shared `QuayRegistry` references `quay-storage-config`, and the
profile supplies the provider-specific `quay_storage` settings.

The same boundary applies to secret management. ARO uses Azure Key Vault as
the secret backend, and the cluster runs External Secrets Operator (ESO) to
deliver credentials to workloads. A self-managed site can use a compatible
secret service it already operates, such as a separately managed HashiCorp
Vault. The platform team owns that service's availability and access policy.
[Argo CD and secret delivery decision](0040-bootstrap-argocd-with-direct-oidc.md)

### ARO implementation

Every ARO profile creates a dedicated storage account and private Blob
container. Terraform stores the account key in the profile's Key Vault and
exports the storage settings and secret name as `quay_storage`. The
`bootstrap-config` target bundles it with the independent `secret_store` and
`argocd_oidc` outputs. The Quay Azure Blob driver uses the account key for
storage operations and signed URLs.
[Quay Azure Blob driver](https://github.com/quay/quay/blob/v3.11.13/storage/azurestorage.py)

Ansible uses the shared `software-factory-secrets` store. Argo CD uses it from
`openshift-gitops`, Quay from `quay-operator`, and the ARO console from
`openshift-config` when external authentication is configured. Each service
defines its own ExternalSecret. ESO authenticates to Key Vault and generates
the Quay configuration bundle in the Quay namespace. Limit creation and
modification of ExternalSecrets in these namespaces to the platform team and
its automation.
[ESO security guidance](https://external-secrets.io/latest/guides/security-best-practices/)

### Consequences

* A site without a compatible backend must provide one before bootstrapping. Quay availability depends on the external service and the network path to it.
* The infrastructure or storage team owns capacity, retention, backup, and recovery for the backend. The factory team owns Quay's configuration and validates its storage access.
* The Azure storage account, Blob data, and Key Vault entry follow the ARO profile's Terraform lifecycle. Use separately managed storage when images must survive cluster replacement.
* Terraform state contains the account key. The bootstrap export contains only non-secret settings and Key Vault references.
* Existing registries require a data migration before changing their backend. Coordinate GitOps rollout on existing deployments that follow the shared manifest.

### Confirmation

Verify a fresh ARO plan includes the account, private container, and vault
entry. Bootstrap a fresh profile and check ExternalSecret readiness and the
QuayRegistry `Available` condition. Verify image push, pull, and key rotation.
Repeat the registry checks with a site-local backend in a disconnected
environment using the same Quay manifest.

## Pros and Cons of the Options

### Use object storage outside the factory cluster

* Managed cloud services and shared on-premises storage can serve the factory without a separate operator, capacity pool, and upgrade cycle in every cluster.
* Each environment needs a compatible service and an owner for connectivity and service health. Authentication and operations vary by backend.

### Deploy ODF and NooBaa in every factory cluster

* The cluster can supply its own object storage, and the Quay Operator can provision its bucket through an `ObjectBucketClaim`.
* Each cluster must allocate storage capacity, install and upgrade the storage stack, and operate its backup and recovery. Cluster replacement also has to account for the storage hosted there.
