---
status: proposed
date: 2026-12-02
---

# Prefer OpenShift-Hosted Tooling for the Software Factory

## Context and Problem Statement

The software factory is intended to run on Azure Red Hat OpenShift (ARO), Red Hat OpenShift Service on AWS (ROSA), and self-managed OpenShift, including air-gapped clusters. Each environment has its own infrastructure and may offer managed services for capabilities the factory needs. Which services should the factory operate through OpenShift, and where should it rely on the environment?

## Decision Drivers

* Reuse developer workflows, policies, and deployment definitions across environments.
* Manage as much of the factory lifecycle through GitOps and OpenShift operators as the environment supports.
* Keep the factory operable with locally available services and mirrored dependencies in air-gapped environments.
* Give cluster operators a clear handoff from cluster preparation to factory bootstrap.

## Considered Options

* Standardize on supported OpenShift-hosted services where practical.
* Use the managed services available in each environment.

## Decision Outcome

Standardize on supported tooling that can run on OpenShift and meet the factory's requirements across its target environments. Keep factory-owned service configuration and policy in Git. Use Argo CD to reconcile the declared resources and operators to manage the workload lifecycle where supported. Bootstrap establishes the access and resources Argo CD needs to take over reconciliation.

Use OpenShift APIs and standard service interfaces for dependencies. Supply environment-specific endpoints, trust settings, and secret references through configuration. When a capability requires a provider-specific service, document the dependency and its owner at the boundary where the factory consumes it.

Quay is the factory's standard registry for application images. Builds publish to Quay, and Argo CD deploys the image pinned by digest in Git. ARO, ROSA, and self-managed clusters can follow that workflow with their own registry hostname, credentials, and storage configuration. Using Azure Container Registry or Amazon Elastic Container Registry as the default would make registry setup and access depend on the environment. [Quay component configuration](0012-quay-registry-component-configuration.md) · [Container image build workflow](0033-use-konflux-for-container-image-builds.md)

### Consequences

* The factory can reuse its component definitions, developer workflows, and controls across environments.
* The factory team owns the lifecycle of the services it installs, including capacity planning, upgrades, and recovery.
* Air-gapped installations need local Git and registry access, mirrored operator and workload content, and locally available dependencies.

### Confirmation

For each capability, identify the service owner, the configuration GitOps reconciles, and any dependencies the environment supplies. Validate the shared workflow on ARO, ROSA, and self-managed OpenShift, including an air-gapped deployment. For the registry, verify that a build publishes to Quay and that Argo CD deploys the pinned image.

## Pros and Cons of the Options

### Standardize on supported OpenShift-hosted services where practical

* Reuses the same service APIs, integration patterns, and GitOps configuration across environments.
* Consumes cluster capacity and puts service operations on the factory team.

### Use the managed services available in each environment

* Can reduce the number of services the factory team operates on the cluster.
* Requires environment-specific integration, access policies, and a separate plan for air-gapped deployments.

## More Information

Apply this principle first to Argo CD authentication. A follow-up decision will define how the factory consumes the identity configuration available on a prepared cluster and manages Argo CD access through GitOps. Use that work to define the bootstrap contract, including what a cluster operator supplies before bootstrap and which dependencies the factory installs and manages for each enabled capability.
