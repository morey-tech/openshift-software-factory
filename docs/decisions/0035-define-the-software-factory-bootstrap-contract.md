---
status: proposed
date: 2026-12-02
---

# Define the Software Factory Bootstrap Contract

## Context and Problem Statement

The software factory accepts prepared OpenShift clusters on ARO, ROSA, and self-managed infrastructure, including air-gapped sites. Each environment has its own provisioning and cluster preparation workflow. What must those workflows supply before Ansible can install OpenShift GitOps, and what does Argo CD take over after the first sync? [OpenShift-hosted tooling decision](0034-prefer-openshift-hosted-tooling.md)

## Decision Drivers

* Use the same factory bootstrap and component definitions across supported OpenShift environments.
* Give each resource one owner for ongoing changes.
* Put factory configuration and lifecycle management in GitOps as early as possible.
* Make the inputs and readiness checks explicit at each handoff.

## Considered Options

* Standardize on a prepared OpenShift cluster, use Ansible as the bridge, and hand factory lifecycle management to Argo CD.
* Bundle cluster provisioning and factory bootstrap in an environment-specific workflow.

## Decision Outcome

The repository's Ansible playbook is the sole installer of the initial factory GitOps configuration. It uses the OpenShift GitOps operator and Argo CD manifests in `components/openshift-gitops/`. Infrastructure tools and cluster operators deliver the same prepared OpenShift interface regardless of how the cluster was created. The shared bootstrap consumes environment values, credential references, and OpenShift APIs.

For a given factory revision and set of enabled components, clusters that meet this contract should deliver the same factory capabilities and developer workflow across infrastructure providers.

### Prepare the cluster

For a new cluster, the infrastructure operator supplies the permissions, networking, DNS, identity configuration, and installation content needed by the chosen provisioning tools. An existing cluster can enter at the same handoff after its operator verifies the required capabilities.

Cluster preparation delivers a reachable OpenShift API, a kubeconfig with API trust and bootstrap permissions, and access to the operator catalogs and images needed to start GitOps. It also supplies the ingress, DNS, and persistent storage facilities required by the selected factory components. On ARO, Ansible uses the temporary admin kubeconfig to seed the pull secret. It installs External Secrets Operator, which syncs the OpenShift console credential from the profile's Key Vault. [ARO bootstrap preparation](0042-prepare-aro-clusters-during-bootstrap.md)

### Seed GitOps through the first sync

The deployment supplies the bootstrap Git repository, revision, and configuration path. Make that source and any Git sources it references reachable from Argo CD, with repository credentials and CA trust supplied before the first sync where required. In an air-gapped environment, an existing local Git source and mirrored operator and image content provide these inputs.

Ansible checks the prepared cluster and bootstrap inputs, installs OpenShift GitOps, and applies the initial factory Argo CD configuration. It seeds the standalone `openshift-gitops-instance` Application, waits for the AppProjects, then seeds the `bootstrap` root Application. The standalone Application reconciles the Argo CD instance from the same versioned configuration Ansible used. The root Application loads the operator and operand ApplicationSets. Ansible owns the creation and recovery of these two entry points. Argo CD takes over the resources they reference, including the OpenShift GitOps operator. The first successful sync proves that Argo CD can read and reconcile the source with its own credentials. [Root Application ownership](0002-deploy-root-application-with-ansible.md) · [Standalone instance ownership](0011-decouple-gitops-instance-from-bootstrap-cascade.md)

The supplied kubeconfig is the authentication input for Ansible. The Argo CD controller uses its Kubernetes service account and repository access for reconciliation. Ansible configures Argo CD browser sign-in using the selected cluster's OIDC application settings. [Argo CD OIDC decision](0040-bootstrap-argocd-with-direct-oidc.md)

### Reconcile the factory and its dependencies

Argo CD manages the declared factory operators, instances, and policies. OpenShift operators manage the workloads those resources describe. For each enabled component, declare whether its dependencies are supplied by the cluster or installed through GitOps, and make the component wait for those dependencies to be ready.

Argo CD installs cert-manager as a GitLab dependency. Quay needs object storage supplied outside the factory cluster. Each environment provides a compatible backend, from a managed cloud service to a site-local endpoint for disconnected installations. Likewise, the environment provides the secret backend and the factory runs External Secrets Operator to deliver credentials. [Cluster prerequisites](../prerequisites.md) · [Quay storage decision](0041-use-external-object-storage-for-quay.md) · [Certificate decision](0052-install-cert-manager-through-gitops.md)

### Consequences

* Infrastructure code can be tailored to each environment while the factory uses a shared bootstrap and component definitions.
* The first sync depends on cluster preparation, registry access, and an existing Git source. Subsequent factory changes flow through GitOps.
* Each factory dependency needs an owner and a readiness check. Each environment needs to supply the access and trust required for its configuration.

### Confirmation

* Before bootstrapping, verify API access and permissions with the supplied kubeconfig, and confirm the required catalog, image, and Git access.
* Verify that Ansible creates the two entry-point Applications and that both sync from the declared source. Confirm the first Git reconciliation preserves the selected Argo CD configuration.
* Verify that a factory component reconciles from a Git change and waits for its declared dependencies.
* Deploy the same factory revision and set of enabled components on ARO, ROSA, and self-managed OpenShift, including an air-gapped deployment using local sources. Verify that Argo CD reconciles the same set of factory Applications and that a representative developer workflow works in each environment.

## Pros and Cons of the Options

### Standardize on a prepared OpenShift cluster, use Ansible as the bridge, and hand factory lifecycle management to Argo CD

* Reuses the existing factory configuration and gives updates one path through Git.
* Requires a documented preparation step and a versioned configuration for each deployment.

### Bundle cluster provisioning and factory bootstrap in an environment-specific workflow

* Gives each environment a single workflow for provisioning and factory installation.
* Requires maintaining a separate factory bootstrap for each environment.

## More Information

The ARO infrastructure workflow provisions the cluster, registers its Entra application, and supplies the credentials and references used for preparation. Ansible configures the cluster prerequisites and the factory GitOps seed. Argo CD reconciles the shared manifests.

[ADR-0049](0049-limit-ansible-to-the-gitops-bootstrap.md) defines the scope of
the Ansible bridge and the test for which tasks belong on the first-sync path.
