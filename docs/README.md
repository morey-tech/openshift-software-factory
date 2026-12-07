# Documentation

- [Platform capabilities](capabilities.md) describes the software factory's goals across the development lifecycle.
- [Project plan](PLAN.md) tracks the platform and golden-path work.
- [Cluster prerequisites](prerequisites.md) describes what an OpenShift cluster needs to run the factory.
- [Architecture decision records](decisions/) capture design decisions.

  - [Konflux for container image builds](decisions/0033-use-konflux-for-container-image-builds.md)
  - [OpenShift-hosted tooling](decisions/0034-prefer-openshift-hosted-tooling.md)
  - [Software factory bootstrap contract](decisions/0035-define-the-software-factory-bootstrap-contract.md)
  - [Terraform and Azure CLI in Dev Spaces](decisions/0036-install-terraform-and-azure-cli-in-dev-spaces.md)
  - [Persistent workspace home in Dev Spaces](decisions/0037-use-dev-spaces-persistent-workspace-home.md)
  - [Separate Terraform state for each cluster](decisions/0038-isolate-terraform-state-per-cluster.md)
  - [Ansible target selection by cluster profile](decisions/0039-select-ansible-targets-by-cluster-profile.md)
  - [Direct OIDC for the factory Argo CD instance](decisions/0040-bootstrap-argocd-with-direct-oidc.md)
  - [External object storage for Quay](decisions/0041-use-external-object-storage-for-quay.md)
  - [ARO cluster preparation during bootstrap](decisions/0042-prepare-aro-clusters-during-bootstrap.md)
  - [Profile-local bootstrap inputs](decisions/0043-store-bootstrap-inputs-with-the-cluster-profile.md)
  - [Ansible installation in Dev Spaces](decisions/0044-install-ansible-with-workspace-python.md)
  - [Argo CD administrator access with Entra user IDs](decisions/0045-authorize-argocd-administrators-with-entra-user-ids.md)
  - [GitOps ownership after bootstrap](decisions/0046-hand-off-bootstrap-resources-to-gitops.md)
  - [Cluster deployment handoff and artifact cleanup](decisions/0047-prepare-cluster-profiles-for-bootstrap-with-make.md)
  - [Argo CD OIDC credential reconciliation](decisions/0048-reconcile-the-argocd-oidc-external-secret.md)
  - [Minimum Ansible bootstrap boundary](decisions/0049-limit-ansible-to-the-gitops-bootstrap.md)
  - [Managed services for GitLab](decisions/0050-provision-managed-services-for-gitlab.md)
  - [Valkey for GitLab on OpenShift](decisions/0051-run-gitlab-valkey-on-openshift.md)
  - [cert-manager for GitLab through GitOps](decisions/0052-install-cert-manager-through-gitops.md)
  - [ARO worker sizing for nmorey](decisions/0053-size-nmorey-aro-workers-for-factory-workloads.md)
  - [Fixed replica counts for Quay and Clair](decisions/0054-run-quay-and-clair-with-fixed-replicas.md)
  - [OpenShift readiness check before bootstrap](decisions/0055-check-openshift-readiness-before-bootstrap.md)
