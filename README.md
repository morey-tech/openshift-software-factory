# Enterprise Software Factory on OpenShift

A reference implementation for bootstrapping a portable, GitOps-managed software factory on Red Hat OpenShift.

## What is this?

The goal is a self-service golden path from project creation to deployment. Platform teams retain control of source code, model access, dependencies, and release policy.

### Planned workflow

1. Scaffold a project in Red Hat Developer Hub, with separate source and GitOps repositories in self-hosted GitLab.
2. Develop in an OpenShift Dev Spaces workspace. Coding agents use organization-controlled models served by OpenShift AI through Models-as-a-Service.
3. Build and test changes with Konflux, generate software bills of materials (SBOMs) and signed provenance, and evaluate release policies.
4. Promote an approved image from Red Hat Quay by recording its digest in the GitOps repository. OpenShift GitOps deploys the pinned image.

The portability goal is to deliver the same factory capabilities and developer workflow on any supported OpenShift cluster that meets the bootstrap contract. The factory shares workspace, build, policy, and GitOps definitions across managed cloud and on-premises OpenShift. Air-gapped sites meet the same contract with local services and mirrored dependencies. [Bootstrap contract](docs/decisions/0035-define-the-software-factory-bootstrap-contract.md)

See [Platform Capabilities](docs/capabilities.md) for more about each phase of the software development lifecycle.

## Status

**Under active development.** The GitOps bootstrap and several core components are in place. The next integration milestone is a Konflux pilot that builds an application from GitLab, publishes its image to Quay, and promotes the digest through GitOps. See the [Project Plan](docs/PLAN.md).

## How it works

```
Prepared OpenShift cluster
  └── Ansible installs OpenShift GitOps and starts the factory Argo CD instance
        ├── Standalone Application → reconciles the Argo CD instance
        └── Root Application → creates two ApplicationSets
              ├── Operators AppSet → components/*/operator/config.json
              └── Operands AppSet  → components/*/instance/config.json
```

Adding a component means adding a folder under `components/` with `operator/` and/or `instance/` subdirectories, each containing a `config.json`. The ApplicationSets use the git files generator to discover these and template Argo CD Applications automatically.

## Repository Structure

```
ansible/          # Bootstrap and teardown playbooks
bootstrap/        # ApplicationSets (operators + operands) — managed by Argo CD
catalog/          # Developer Hub templates and repository skeletons
components/       # Per-component operator and instance manifests
docs/             # Architecture docs, ADRs, and project plan
terraform/        # Per-cluster OpenShift profiles and platform modules
```

Ansible defines the root Application outside its sync path to avoid a circular dependency. [ADR 0002](docs/decisions/0002-deploy-root-application-with-ansible.md)

## Getting Started

To provision an OpenShift cluster, start with the [Terraform cluster guide](terraform/README.md).
Git ignores saved `*.tfplan` files throughout this repository because they can contain credentials.

For prerequisites, cluster access, and bootstrap steps, see the [Ansible bootstrap guide](ansible/README.md).

The [Developer Hub catalog](catalog/README.md) scaffolds Quarkus source and GitOps repositories. A platform maintainer registers the app with Argo CD after a published image digest is pinned in the GitOps repository.

### OpenShift Dev Spaces

Dev Spaces persists `/home/user` separately for each workspace. This preserves Codex and OpenCode local history, settings, and file-based sign-ins when you stop and start the same workspace. Preserve the original workspace PVC when migrating state from the earlier dedicated mounts. [Workspace devfile](devfile.yaml) · [Persistent home decision](docs/decisions/0037-use-dev-spaces-persistent-workspace-home.md)

The persistent home gives the installers a writable `~/.local` that survives workspace restarts. The devfile automatically runs the installers for Ansible, GitHub CLI (`gh`), Terraform, and Azure CLI (`az`) at workspace startup. The CLI tasks reuse compatible tools already on `PATH`. To rerun an installer, open **Tasks: Run Task** in the Command Palette and select **Install Ansible**, **Install GitHub CLI**, **Install Terraform**, or **Install Azure CLI**.

The GitHub CLI and Terraform tasks verify release archives for Linux x86-64 and ARM64 and install their binaries in `~/.local/bin`. The Ansible task uses Python 3.11 to install the bootstrap requirements in the workspace user's home and makes `ansible-playbook` available on `PATH`. Azure CLI uses a dedicated virtual environment. [GitHub CLI decision](docs/decisions/0032-install-github-cli-in-dev-spaces.md) · [Terraform and Azure CLI decision](docs/decisions/0036-install-terraform-and-azure-cli-in-dev-spaces.md) · [Ansible installation decision](docs/decisions/0044-install-ansible-with-workspace-python.md)

## Documentation

- [Platform Capabilities](docs/capabilities.md)
- [Project Plan](docs/PLAN.md)
- [Architecture Decision Records](docs/decisions/)

### Architecture Decision Records

Key design choices are captured as ADRs in [docs/decisions/](docs/decisions/). Each ADR documents the context, the options considered, and the rationale for the chosen approach. When a decision affects how you extend or operate this repository, the relevant ADR is referenced inline. Reading the ADRs is the fastest way to understand *why* the system is structured the way it is, not just *how* it works.

## License

Distributed under the Apache 2.0 License. See [LICENSE](LICENSE) for more information.
