---
status: accepted
date: 2026-12-03
---

# Use Dev Spaces persistent workspace home

## Context and Problem Statement

Developers need Codex and OpenCode history, settings, and file-based credentials to survive a workspace restart. The existing Devfile mounts two individual directories. The nested OpenCode mount also leaves root-owned parent directories that block installers writing under `~/.local`.

## Decision Drivers

* Preserve local state across stop and start of the same workspace.
* Use the storage and home initialization built into Dev Spaces.
* Verify the home directory in a separate workspace with installer hooks disabled.

## Considered Options

* Enable Dev Spaces persistent home with per-workspace storage.
* Keep dedicated application mounts and adjust their layout or the tools image.

## Decision Outcome

Enable `spec.devEnvironments.persistUserHome.enabled` in the CheCluster and retain the per-workspace PVC strategy. Remove the individual Codex and OpenCode mounts from the Devfile. Dev Spaces initializes the persistent home using the workspace's Universal Developer Image. [Red Hat persistent home documentation](https://docs.redhat.com/en/documentation/red_hat_openshift_dev_spaces/3.30/configure-con_persistent_user_home)

### Consequences

* The setting applies across the Dev Spaces instance. Each non-ephemeral workspace keeps its own home.
* Existing state in the dedicated volumes needs a one-time copy before switching an existing workspace to the revised Devfile. Preserve the original PVC and confirm the active state paths before migrating credentials or history.
* The installer tasks are available manually during the persistent-home test.

### Confirmation

After GitOps reconciliation, create a separate workspace using the revised Devfile. Verify that `/home/user` is mounted on its workspace PVC and can be written by the workspace user. Create a test file under `~/.local/share`, stop and start the same test workspace, and verify that the file persists. The existing workspace's state migration is a separate operation.

## Pros and Cons of the Options

### Enable Dev Spaces persistent home

* Persists standard home paths with built-in initialization.
* Requires migrating data already stored in the dedicated volumes.

### Keep dedicated application mounts

* Keeps state at its existing storage locations.
* Requires managing individual state paths and ensuring the mount parents are writable.
