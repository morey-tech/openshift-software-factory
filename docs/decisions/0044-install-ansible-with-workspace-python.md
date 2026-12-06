---
status: accepted
date: 2026-12-06
---

# Install Ansible with the Dev Spaces Python

## Context and Problem Statement

The Dev Spaces image's default Python lacks pip, so its existing Ansible
startup task can fail. The workspace image provides pip with Python 3.11.
How should the workspace make Ansible and the bootstrap dependencies
available?

## Decision Drivers

* Install with workspace user permissions.
* Reuse the repository's Ansible requirements.
* Run the playbook and Kubernetes client with the same interpreter.
* Keep Ansible dependencies separate from Azure CLI dependencies.

## Considered Options

* Install Ansible in the workspace user's Python package directory.
* Install Ansible into a dedicated workspace virtual environment.
* Preinstall Ansible and its dependencies in a workspace image.

## Decision Outcome

The **Install Ansible** startup task runs `python3.11 -m pip install --user`
with `ansible/requirements.txt`, then checks for `kubernetes.core.k8s`.
Pip installs the Ansible commands in `~/.local/bin`, which is already on
the workspace PATH. Azure CLI keeps its dedicated virtual environment.
[Azure CLI workspace installation](0036-install-terraform-and-azure-cli-in-dev-spaces.md)

### Consequences

* Each workspace's persistent home stores its installed Ansible packages.
* The first install needs access to the configured Python package index.

### Confirmation

Run **Install Ansible** in a fresh workspace and verify that
`ansible-playbook --version` reports Python 3.11. Run the bootstrap
playbook's syntax check and repeat the installer to verify that it reuses
the installed packages.

## Pros and Cons of the Options

### Install Ansible in the workspace user's Python package directory

* Uses the image's Python 3.11 and existing startup task.
* Shares the user package directory with other Python 3.11 tools.
* Downloads packages on the first workspace start.

### Install Ansible into a dedicated workspace virtual environment

* Maintains a separate set of Python dependencies for Ansible.
* Requires a separate install path and a way to expose the commands.

### Preinstall Ansible and its dependencies in a workspace image

* Makes the tools available as soon as the container starts.
* Requires a workspace image build and update workflow.
