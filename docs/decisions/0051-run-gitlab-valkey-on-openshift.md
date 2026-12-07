---
status: accepted
date: 2026-12-07
---

# Run GitLab's Valkey service on OpenShift

## Context and Problem Statement

GitLab 19 uses Redis or Valkey for sessions and background jobs. The GitLab
chart requires a separate service. [ADR-0050](0050-provision-managed-services-for-gitlab.md)
selected Azure Managed Redis for ARO. In Canada Central, Terraform could
create GitLab's PostgreSQL and Blob resources, but Azure rejected both
Redis create attempts for `nmorey`. A regional preflight sweep found no
Azure Managed Redis SKU that could be provisioned for the subscription.
[GitLab Redis and Valkey requirements](https://docs.gitlab.com/install/requirements/#redis-or-valkey)

How can the factory run GitLab in Canada Central when Azure Managed Redis
capacity is unavailable or unreliable for new deployments?

## Decision Drivers

* Keep GitLab and its data services in Canada Central.
* Allow an existing ARO profile to complete provisioning during a managed Redis capacity shortage.
* Preserve authentication, TLS, and persistent storage for GitLab's session and queue data.
* Keep the service in the factory's GitOps deployment and preserve the independent lifecycle of each profile.

## Considered Options

* Run a dedicated Valkey instance in OpenShift.
* Keep Azure Managed Redis and wait for regional capacity.
* Run Valkey on a private Azure VM in the profile's virtual network.
* Use a third-party managed Valkey service in the same Azure region.

## Decision Outcome

Deploy Valkey 7.2 with the GitLab instance Application. Use a standalone
StatefulSet and a persistent volume with append-only persistence. Keep
`noeviction` so memory pressure cannot silently evict GitLab queue and
session keys. Restrict incoming connections to pods in `gitlab-system`.
OpenShift issues the serving certificate and supplies the CA bundle that
the GitLab chart trusts.
[GitLab Helm external Redis configuration](https://docs.gitlab.com/charts/advanced/external-redis/) · [OpenShift service serving certificates](https://docs.redhat.com/en/documentation/openshift_container_platform/4.22/html/security_and_compliance/configuring-certificates)

This updates the Redis decision in ADR-0050. The ARO Terraform profile
retains private PostgreSQL and Blob storage and publishes their settings
to Key Vault. External Secrets Operator generates a password in
`gitlab-valkey-auth` for GitLab and Valkey with the `CreatedOnce` refresh
policy. The password stays in the cluster. Argo CD starts Valkey before it
applies the GitLab CR.

### Consequences

* Factory deployment no longer depends on Azure Managed Redis capacity in the selected region.
* Argo CD reconciles Valkey. Each factory owns its resource sizing, patching, recovery, and storage lifecycle.
* The single replica has a maintenance or recovery interruption when its Pod or volume is unavailable. A production deployment should assess replication and recovery against its availability requirements.

### Confirmation

Verify the Terraform plan for `nmorey` preserves the existing PostgreSQL
and Blob resources. After applying the plan and letting GitOps reconcile,
verify the ExternalSecret, Valkey StatefulSet, GitLab readiness, and a
background job. Verify Valkey restores data from its PVC after a restart.

## Pros and Cons of the Options

### Valkey in OpenShift

* Uses the same GitOps configuration on prepared OpenShift clusters and the profile's storage class.
* Shares worker capacity and the ARO cluster failure domain with GitLab.

### Azure Managed Redis

* Azure operates the cache, maintenance, and availability features.
* The regional capacity shortage blocked this profile across all published SKUs tested.
  [Azure Managed Redis capacity guidance](https://learn.microsoft.com/en-us/azure/redis/troubleshoot-insufficient-capacity)

### Valkey on a private Azure VM

* Separates Valkey's compute lifecycle from ARO.
* Adds VM provisioning, operating system maintenance, and failover work to each profile.

### Third-party managed Valkey

* A vendor can operate Valkey in the required region if regional capacity and private connectivity are available.
* Introduces a vendor account and service, networking, and data-residency review.

## More Information

### Canada Central provisioning evidence

The checks targeted `Microsoft.Cache/redisEnterprise` in the `nmorey-rg`
resource group on **2026-12-06 UTC**. The Terraform attempts requested a
private Azure Managed Redis instance. Each failed with HTTP 409 and
`CacheCapacityUnavailable`.

| Terraform create attempt | UTC timestamp | Azure error | Correlation ID | Request ID |
| --- | --- | --- | --- | --- |
| `Balanced_B1` | 23:26:22 | `CacheCapacityUnavailable` | `ea596ad1-3987-4cbf-58aa-a1a9af8298b1` | `b125e228-b0ef-4aa9-8ecc-58683a3e486e` |
| `Balanced_B3` | 23:36:10 | `CacheCapacityUnavailable` | `5542b232-da51-1f64-571a-fbc675e55797` | `bc09f965-4b29-4989-b9ec-184857eff737` |

The SKU sweep used the Canada Central Azure retail catalog as its input list.
Each candidate was checked with `az deployment group validate` at
`Provider` validation level using API version `2025-07-01`, with public
network access disabled and TLS 1.2.
These preflight requests checked provider eligibility at that time. A dash
means only the HA-enabled check ran for that SKU.

Each `CacheCapacityUnavailable` response used this message with the attempted SKU.

```text
<SKU> is not currently available in Canada Central due to insufficient capacity. Try an alternate SKU or region.
```

For `ComputeOptimized_X1`, API version `2026-09-01` also reported
`BadRequest` with the detail
`sku.name - ComputeOptimized_X1 is not supported for new cache creation in Canada Central.`
The same preflight accepted `Balanced_B1` and `Balanced_B3` in Canada East
with HA enabled.

| SKU | HA enabled | HA disabled |
| --- | --- | --- |
| `Balanced_B0` | `CacheCapacityUnavailable` | `CacheCapacityUnavailable` |
| `Balanced_B1` | `CacheCapacityUnavailable` | `CacheCapacityUnavailable` |
| `Balanced_B3` | `CacheCapacityUnavailable` | `CacheCapacityUnavailable` |
| `Balanced_B5` | `CacheCapacityUnavailable` | `CacheCapacityUnavailable` |
| `Balanced_B10` | `CacheCapacityUnavailable` | `CacheCapacityUnavailable` |
| `Balanced_B20` | `CacheCapacityUnavailable` | `CacheCapacityUnavailable` |
| `Balanced_B50` | `CacheCapacityUnavailable` | — |
| `Balanced_B100` | `CacheCapacityUnavailable` | — |
| `Balanced_B150` | `CacheCapacityUnavailable` | — |
| `Balanced_B250` | `CacheCapacityUnavailable` | — |
| `Balanced_B350` | `CacheCapacityUnavailable` | — |
| `Balanced_B500` | `CacheCapacityUnavailable` | — |
| `Balanced_B700` | `CacheCapacityUnavailable` | — |
| `Balanced_B1000` | `CacheCapacityUnavailable` | — |
| `ComputeOptimized_X1` | `BadRequest` | `BadRequest` |
| `ComputeOptimized_X3` | `CacheCapacityUnavailable` | `CacheCapacityUnavailable` |
| `ComputeOptimized_X5` | `CacheCapacityUnavailable` | `CacheCapacityUnavailable` |
| `ComputeOptimized_X10` | `CacheCapacityUnavailable` | `CacheCapacityUnavailable` |
| `ComputeOptimized_X20` | `CacheCapacityUnavailable` | `CacheCapacityUnavailable` |
| `ComputeOptimized_X50` | `CacheCapacityUnavailable` | — |
| `ComputeOptimized_X100` | `CacheCapacityUnavailable` | — |
| `ComputeOptimized_X150` | `CacheCapacityUnavailable` | — |
| `ComputeOptimized_X250` | `CacheCapacityUnavailable` | — |
| `ComputeOptimized_X350` | `CacheCapacityUnavailable` | — |
| `ComputeOptimized_X500` | `CacheCapacityUnavailable` | — |
| `ComputeOptimized_X700` | `CacheCapacityUnavailable` | — |
| `FlashOptimized_A250` | `CacheCapacityUnavailable` | — |
| `FlashOptimized_A500` | `CacheCapacityUnavailable` | — |
| `FlashOptimized_A700` | `CacheCapacityUnavailable` | — |
| `FlashOptimized_A1000` | `CacheCapacityUnavailable` | — |
| `FlashOptimized_A1500` | `CacheCapacityUnavailable` | — |
| `FlashOptimized_A2000` | `CacheCapacityUnavailable` | — |
| `FlashOptimized_A4500` | `CacheCapacityUnavailable` | — |
| `MemoryOptimized_M10` | `CacheCapacityUnavailable` | `CacheCapacityUnavailable` |
| `MemoryOptimized_M20` | `CacheCapacityUnavailable` | `CacheCapacityUnavailable` |
| `MemoryOptimized_M50` | `CacheCapacityUnavailable` | — |
| `MemoryOptimized_M100` | `CacheCapacityUnavailable` | — |
| `MemoryOptimized_M150` | `CacheCapacityUnavailable` | — |
| `MemoryOptimized_M250` | `CacheCapacityUnavailable` | — |
| `MemoryOptimized_M350` | `CacheCapacityUnavailable` | — |
| `MemoryOptimized_M500` | `CacheCapacityUnavailable` | — |
| `MemoryOptimized_M700` | `CacheCapacityUnavailable` | — |
| `MemoryOptimized_M1000` | `CacheCapacityUnavailable` | — |
| `MemoryOptimized_M1500` | `CacheCapacityUnavailable` | — |
| `MemoryOptimized_M2000` | `CacheCapacityUnavailable` | — |
