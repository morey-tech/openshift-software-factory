---
status: accepted
date: 2026-12-07
---

# Replace the GitLab platform Job when its script changes

## Context and Problem Statement

The GitLab platform Job creates factory groups and seeds the catalog
repository. Kustomize originally generated its script ConfigMap with a
fixed name. Script edits changed the ConfigMap contents while the Job
still referenced the same name in its pod template. A completed Job could
therefore report success after Argo CD synced a corrected script, even
though the script had never run. [GitLab platform bootstrap](0024-gitlab-group-init-job-for-bootstrap.md) · [Kubernetes ConfigMaps](https://kubernetes.io/docs/concepts/configuration/configmap/#mounted-configmaps-are-updated-automatically)

## Decision Drivers

* Run the platform Job when a script change reaches GitOps.
* Give operators a stable logical Job name for logs and status.
* Keep credential-generating Jobs and their dependent Secrets out of the replacement policy.

## Considered Options

* Hash the platform script ConfigMap and use client-side force apply for the Job.
* Change the Job name manually when a new run is required.
* Delete and recreate the Job on every Argo CD sync.

## Decision Outcome

Generate the platform script ConfigMap with Kustomize's content hash.
Kustomize writes the generated name to the Job's volume reference. Use
`Force=true,ServerSideApply=false` on `job-gitlab-platform-init` so Argo CD
uses client-side apply and recreates the Job when Kubernetes rejects an
immutable pod-template change. An unchanged template can be applied in
place. Apply the new ConfigMap before the Job's sync wave and prune old
hashed ConfigMaps after the new run completes. [Argo CD force sync](https://argo-cd.readthedocs.io/en/stable/user-guide/sync-options/#force-sync) · [Kubernetes apply implementation](https://github.com/kubernetes/kubectl/blob/v0.35.9/pkg/cmd/apply/patcher.go#L374-L385)

### Consequences

* Platform script changes and other pod-template changes trigger a new run without a manual rename.
* The platform script can resume a partial setup and leaves existing catalog commits intact.
* Credential-generating Jobs continue to use stable ConfigMap names. Their generated Secrets are tied to the owning Job's UID. [Secret ownership](0018-job-generated-secrets-with-owner-references.md)

### Confirmation

Render two script revisions and verify that each uses a distinct ConfigMap
name and that both render the same Job name. After GitOps sync, verify
that a script revision changes the platform Job UID and that an unrelated
change leaves the Job UID in place. Confirm the replacement Job completes,
the catalog is seeded, and the platform token Secrets remain available.

## Pros and Cons of the Options

### Hash the script ConfigMap and use client-side force apply

* Connects the script content to the desired Job template with standard Kustomize name rewriting.
* Relies on Argo CD's client-side apply mode for this Job.

### Change the Job name manually

* Uses ordinary create and prune operations.
* Requires each script author to remember when to rename the Job.

### Delete and recreate on every sync

* Runs the latest script on all syncs.
* Repeats the Job during unrelated instance changes.
