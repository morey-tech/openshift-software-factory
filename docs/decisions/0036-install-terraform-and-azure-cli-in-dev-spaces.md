---
status: proposed
date: 2026-12-02
---

# Install Terraform and Azure CLI in Dev Spaces

## Context and Problem Statement

Preparing an ARO HCP cluster from the workspace requires Terraform 1.9 or later and Azure CLI with the unified `aro` extension. The workspace already provides Python 3.11, `jq`, and `oc`. How should it supply the remaining tools for both new and existing workspaces? [GitHub CLI workspace installation](0032-install-github-cli-in-dev-spaces.md) · [ARO HCP CLI prerequisites](https://learn.microsoft.com/en-us/azure/openshift/howto-create-custom-hosted-cluster)

## Decision Drivers

* Install the tools with workspace user permissions.
* Use the same commands at startup and when a developer reruns an editor task.
* Reuse installed tools that meet the ARO preparation requirements.
* Keep Azure CLI's Python dependencies separate from the workspace's Ansible installation.

## Considered Options

* Install the tools at startup in the existing workspace image.
* Build and maintain a workspace image with the tools preinstalled.

## Decision Outcome

Add **Install Terraform** and **Install Azure CLI** commands to `devfile.yaml` and run them at `postStart`. Terraform 1.9 or later can be reused from `PATH`. Otherwise, the command verifies the pinned Terraform 1.9.8 archive for Linux x86-64 or ARM64 and installs the executable in `~/.local/bin`. [Terraform 1.9.8 checksums](https://releases.hashicorp.com/terraform/1.9.8/terraform_1.9.8_SHA256SUMS)

Reuse Azure CLI 2.93 or later from `PATH`. Otherwise, install Azure CLI 2.94.0 into a Python 3.11 virtual environment under `~/.local/share/azure-cli` and expose `az` in `~/.local/bin`. The same task installs the unified `aro` extension at version 1.0.14 when the installed version is missing or older. It verifies that the ARO HCP credential command is available. Azure authentication remains part of operator setup. [Microsoft Azure CLI package](https://pypi.org/project/azure-cli/2.94.0/) · [Azure CLI extension management](https://learn.microsoft.com/en-us/cli/azure/extension#az-extension-add)

### Consequences

* The existing workspace image can provide the tooling with user permissions.
* The first install needs access to the Terraform release archive, the Python package index, and the Azure CLI extension index and wheel. Subsequent runs can reuse installed tools.

### Confirmation

In a fresh workspace, run `terraform version`, `az version`, and `az aro hcp cluster request-credential --help`. Rerun both install tasks from **Tasks: Run Task** and verify that they use the available tools.

## Pros and Cons of the Options

### Install the tools at startup in the existing workspace image

* Uses the existing devfile and workspace image.
* Downloads and installs the tools on first use.

### Build and maintain a workspace image with the tools preinstalled

* Makes the tools available when the container starts.
* Requires an image build, registry, and upgrade workflow.
