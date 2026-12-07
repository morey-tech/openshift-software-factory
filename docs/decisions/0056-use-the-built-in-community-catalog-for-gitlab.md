---
status: accepted
date: 2026-12-07
---

# Use the built-in community catalog for the GitLab Operator

## Context and Problem Statement

The factory added a custom OperatorHub.io catalog when the GitLab Operator
was missing from the built-in OpenShift catalogs on 4.21. The custom
catalog runs in `openshift-marketplace`, which makes it visible to OLM when
resolving subscriptions across the cluster. During a fresh `nmorey`
bootstrap, cert-manager's subscription reported `ResolutionFailed` while
the custom GitLab catalog was starting, even though cert-manager uses the
Red Hat catalog. [Original catalog workaround](0017-gitlab-operator-custom-catalogsource.md) · [OpenShift catalog health requirements](https://docs.redhat.com/en/documentation/openshift_container_platform/4.22/html-single/operators/index)

## Decision Drivers

* Keep the GitLab Operator installable through OLM on supported profiles.
* Avoid making unrelated operator installs depend on the startup of an extra catalog.
* Preserve Argo CD ownership of factory operator subscriptions.

## Considered Options

* Use OpenShift's built-in `community-operators` catalog.
* Keep the custom catalog in the GitLab namespace.
* Keep the custom global catalog and stage operator synchronization around its readiness.

## Decision Outcome

Use the built-in `community-operators` catalog for GitLab's `stable` channel
and let Argo CD prune the custom CatalogSource. The built-in catalog on
`nmorey` exposes `gitlab-operator-kubernetes.v3.6.3` with the same operator
image digest as the installed operator. Its published bundle declares
`com.redhat.openshift.versions: v4.12-v4.22`, which covers the releases that
originally required the workaround.
[Published bundle metadata source](https://github.com/redhat-openshift-ecosystem/community-operators-prod/tree/main/operators/gitlab-operator-kubernetes)

The factory creates its optional components after Argo CD's first sync.
The cluster version check stays at the Ansible bootstrap boundary, and
GitOps uses the catalog that the platform already provides.
[Ansible bootstrap boundary](0049-limit-ansible-to-the-gitops-bootstrap.md) · [Version readiness](0055-check-openshift-readiness-before-bootstrap.md)

### Consequences

* Factory bootstrap no longer starts the extra OperatorHub.io registry pod.
* GitLab Operator installation and updates depend on package availability in `community-operators`.

### Confirmation

After Argo CD syncs `gitlab-operator`, verify that the Subscription points
to `community-operators`, its installed ClusterServiceVersion remains
`Succeeded`, and Argo CD prunes `gitlab-operator-catalog`. During the next
fresh bootstrap, confirm that both GitLab and cert-manager subscriptions
resolve and their ClusterServiceVersions reach `Succeeded`.

## Pros and Cons of the Options

### Use the built-in community catalog

* Uses the catalog OpenShift already loads and maintains.
* Depends on the community bundle's compatibility declarations for future OpenShift releases.

### Keep a custom catalog in the GitLab namespace

* Limits the GitLab catalog's visibility to its consumer namespace.
* Retains another catalog image and startup dependency for GitLab.

### Wait for the custom global catalog

* Allows the operator rollout to begin after the catalog serves requests.
* Requires staging across GitOps Applications and keeps the extra catalog visible to unrelated subscriptions.

## More Information

On 2026-12-07 UTC the GitLab CatalogSource and cert-manager Subscription
were created at 14:36:43. The image pulled in about six seconds and the
registry container started at 14:36:54. Its startup probe timed out while
port 50051 was unavailable. At 14:37:08 cert-manager reported `ListBundles`
failed with `error reading server preface: http2: frame too large`. The
registry began serving at 14:37:54, the pod became Ready at 14:37:56, and
the first successful `ListBundles` completed at 14:38:00 in about 202 ms.
The GitLab install plan was created at 14:38:17. The OpenShift update
completed at 14:44:10, after the catalog was already answering requests.

The timing ties the resolution failure to catalog startup. The error
describes an invalid HTTP/2 server preface. An HTTP/1.1 intermediary
response can produce it, and the original response bytes were unavailable.
The image pull and subsequent gRPC calls succeeded on the same pod.
[gRPC preface error](https://github.com/grpc/grpc-go/issues/6826)

For a platform catalog, check `status.connectionState.lastObservedState`
for `READY` and confirm the required package and channel appear in
`PackageManifest`. On `nmorey`, the built-in catalogs use `spec.address`
to reach the hosted service, so their connection state is visible through
the guest API even when the backing Service runs outside the guest.
