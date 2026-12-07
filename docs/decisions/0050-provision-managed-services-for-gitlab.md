---
status: accepted
date: 2026-12-06
---

# Provision managed services for GitLab

[ADR-0051](0051-run-gitlab-valkey-on-openshift.md) replaces the Azure Managed
Redis portion of this decision with Valkey on OpenShift.

## Context and Problem Statement

GitLab chart 10 removed the bundled PostgreSQL, Redis, and MinIO services.
The GitLab Operator on a fresh ARO cluster accepts chart 10 and rejects the
previous chart 9 pin. GitLab 19 also removed the password grant that the
factory's GitLab and Developer Hub jobs used to obtain API credentials.
[GitLab chart 10 upgrade notes](https://docs.gitlab.com/charts/releases/10_0/)

How should each profile provide the services and credentials required to
deploy GitLab and bootstrap its integrations?

## Decision Drivers

* Deploy and destroy each factory cluster and its GitLab dependencies independently.
* Preserve unattended installation through Terraform and GitOps.
* Keep the GitLab manifests portable across cloud providers and prepared sites.
* Reach the database, cache, and object storage over private connections.

## Considered Options

* Provision cloud-managed services with each Terraform profile.
* Run PostgreSQL and Redis under GitOps in each OpenShift cluster and use external object storage.
* Pin an older GitLab Operator and keep the bundled chart dependencies.

## Decision Outcome

Provision cloud-managed services with each Terraform profile. The ARO root
provides PostgreSQL Flexible Server 17, Azure Managed Redis, and a dedicated
Blob account with private endpoints and VNet DNS links. PostgreSQL and Redis
require encrypted connections. The profile owns the GitLab database, cache,
containers, and their private DNS zones.

Terraform writes the connection settings to the profile Key Vault under
`gitlab-services`. The factory's existing External Secrets store supplies a
Kubernetes Secret with the same name in `gitlab-system`. Other platforms can
implement the contract with a compatible PostgreSQL server, Redis endpoint,
and GitLab object storage connection. GitOps configures GitLab and the
OpenShift ingress.

After GitLab initializes the database, a GitOps Job runs the Rails runner in
GitLab Toolbox to issue separate initial tokens for platform setup and
Developer Hub. Each consumer has access to its own Kubernetes Secret. The
initial root password remains available for interactive sign-in. This updates
the credential flow in [ADR-0020](0020-gitlab-token-job-for-rhdh.md) and
[ADR-0024](0024-gitlab-group-init-job-for-bootstrap.md).
[GitLab personal access tokens](https://docs.gitlab.com/user/profile/personal_access_tokens/)

### Consequences

* The cloud provider maintains the database and cache. Each profile incurs its own service and private endpoint costs.
* Destroying a profile removes its GitLab data services. Back up or migrate data before tearing down a profile that holds work you need.
* Local Terraform state and saved plans contain service credentials. Protect both alongside the profile inputs.
* The Toolbox Job needs pod exec permission in the GitLab namespace. GitLab's automation tokens expire and require rotation if the instance is kept long term.

### Confirmation

Review a Terraform plan for an existing profile to confirm the changes only add
GitLab resources. After Terraform applies and Argo CD reconciles the manifests,
verify the ExternalSecret, GitLab readiness, the software factory catalog
repository, and the Developer Hub integration. Confirm private endpoint DNS
resolution and access to PostgreSQL, Redis, and Blob from the GitLab workloads.

## Pros and Cons of the Options

### Cloud-managed services per profile

* The provider operates core data services outside the worker lifecycle.
* Each cloud root needs an implementation and regional capacity for its services.

### PostgreSQL and Redis under GitOps

* Prepared sites can use the same Kubernetes deployment model.
* The factory would own both services' upgrades, availability, and recovery.

### Older GitLab Operator and bundled services

* Bundled services preserve the previous install model.
* A frozen operator catalog and chart would need separate maintenance and security review.
