---
status: proposed
date: 2026-12-02
---

# Install GitHub CLI in Dev Spaces

## Context and Problem Statement

The repository devfile provisions Ansible in the Universal Developer Image. Developers also need `gh` at workspace startup and a task they can run if the installation needs to be retried.

## Decision Drivers

- The workspace user must be able to install `gh` without root privileges.
- Workspace startup and the editor task should use the same installer.
- The installer should verify the release archive and skip the download when `gh` is already available.

## Considered Options

- Install a prebuilt GitHub CLI release into the workspace user's bin directory.
- Build and maintain a workspace image with GitHub CLI preinstalled.

## Decision Outcome

Use an `install-github-cli` devfile command and bind it to `postStart`. The command installs the pinned GitHub CLI release into `~/.local/bin` and checks the SHA-256 digest for the Linux x86-64 or ARM64 archive. Dev Spaces exposes the same command as the **Install GitHub CLI** task.

### Consequences

- The existing workspace image can run the task with the workspace user's permissions.
- The first install requires network access to GitHub release assets. Updating the pinned version requires updating both archive digests.

### Confirmation

Start a workspace from the updated devfile, run `gh --version` in its terminal, and rerun **Install GitHub CLI** from **Tasks: Run Task** to confirm it finds the existing binary.

## Pros and Cons of the Options

### Install a prebuilt GitHub CLI release

- The devfile owns the version and editor task together.
- A workspace without `gh` downloads the release at startup.

### Build and maintain a workspace image

- The binary is available as soon as the container starts.
- The project needs an image build, publishing, and upgrade workflow.
