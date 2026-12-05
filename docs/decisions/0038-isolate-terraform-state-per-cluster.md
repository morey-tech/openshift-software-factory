---
status: accepted
date: 2026-12-05
---

# Isolate Terraform state per cluster

## Context and Problem Statement

The software factory is designed to run on prepared OpenShift clusters across
clouds and regions. The intended topology can include Azure Red Hat
OpenShift, Red Hat OpenShift Service on AWS, and a central management
cluster hosted on either platform. Every prepared target can run the full
factory through the same Ansible and GitOps workflow. Cluster provisioning
needs to support independent upgrades, parallel replacements, and retirement
of individual clusters. [Software factory bootstrap contract](0035-define-the-software-factory-bootstrap-contract.md)

## Decision Drivers

* Plan, upgrade, replace, and retire one cluster at a time.
* Provision blue and green clusters concurrently with distinct identities,
  endpoints, and Terraform state.
* Express common cluster intent using the same fields across platforms.
* Give cluster-local and shared infrastructure explicit ownership.

## Considered Options

* One Terraform state per cluster, with reusable platform modules.
* A single Terraform state for the entire fleet.
* Separate Terraform states for each cloud or region.

## Decision Outcome

Use one profile under `terraform/clusters/` for each cluster, including the
management cluster. Each profile selects a platform through its `platform`
file and supplies common settings in `terraform.tfvars`. A shared root under
`terraform/roots/` configures providers and calls its platform module for one
cluster. The top-level Makefile selects that root and passes the profile's
inputs, state path, and Terraform data directory to each operation.

The common `cluster` settings cover the name, region, OpenShift versions
and release channels, worker pools, API and ingress visibility, bastion
access, external authentication, and the pull-secret file. Platform modules
translate these settings into their provider's terminology and resources.
Settings specific to a provider can go in an optional provider object in the
same `terraform.tfvars`. ARO is the first implementation. A future ROSA
root under `terraform/roots/rosa/` will call `terraform/modules/rosa/` and
map the same common inputs to AWS and ROSA settings.

Use a new profile to create a replacement cluster alongside the old one.
Prepare and bootstrap it, validate factory workloads, and cut over consumers
before retiring the old profile. Management duties are assigned above the
provisioning layer. The management cluster has its own lifecycle and can
deliver the same OpenShift capabilities as any workload cluster.

### Resource ownership

Each cluster state owns the infrastructure dedicated to that cluster. In
ARO this includes the customer network, cluster Key Vault, and scoped
identities. A future management-cluster service could populate application
secrets in a destination cluster's vault using a scoped identity. Assign
each secret one writer and leave ownership of the vault and Terraform-managed
credentials with the destination cluster.

Resources genuinely shared by multiple clusters, such as a shared DNS zone
or secret store, belong in a separately managed state with explicit owners
and consumer references. The shared backend, secret synchronization, and
management placement will be decided when those capabilities are needed.

### Consequences

* A profile's plan and teardown are scoped to the infrastructure it owns.
* Each operator must select the correct profile and cloud account. State is
  local initially. Team operation will need a backend with access controls
  and locking for each profile.
* Cluster cutover and shared resource dependencies are managed explicitly.
  Terraform interfaces can evolve as the ROSA implementation reveals useful
  common settings.

### Confirmation

Initialize two test profiles and verify that each resolves a different
state path and provider data directory. Test an ARO plan through the
platform root. Verify a future ROSA profile can use the same common inputs
and Ansible handoff while keeping its own state.

## Pros and Cons of the Options

### One Terraform state per cluster

* Scopes upgrades and teardown to a single cluster.
* Requires separate state management for each cluster and for shared resources.

### A single Terraform state for the entire fleet

* Resolves dependencies across the fleet in one graph.
* Couples plans, state locking, and teardown across independent clusters.

### Separate states for each cloud or region

* Separates provider credentials and limits the scope of a state.
* Couples the lifecycle of clusters that share a provider or region.
