---
status: accepted
date: 2026-12-02
---

# Use Konflux for Container Image Builds

## Context and Problem Statement

The golden path defined a shared Tekton pipeline and a PipelineRun template for each scaffolded source repository. Its build steps pushed container images to Quay and wrote the image reference directly to the app's GitOps repository. How should the software factory provide a standard build workflow across OpenShift environments?

## Decision Drivers

* Use an upstream build workflow and reduce maintenance of custom Tekton pipelines, tasks, and triggers.
* Standardize onboarding and image builds for GitLab source repositories.
* Preserve Developer Hub scaffolding, Dev Spaces, and the source and GitOps repository split from [ADR 0031](0031-separate-app-and-gitops-repositories.md).
* Keep deployment under Argo CD with image promotion recorded in Git.

## Considered Options

* Adopt upstream Konflux for container image builds.
* Maintain a software factory-owned Tekton build pipeline and scaffold its PipelineRuns.

## Decision Outcome

Adopt upstream Konflux to build and publish application container images. Use Konflux component onboarding and its standard build pipelines for GitLab source repositories. Tekton is the execution engine for those pipelines on OpenShift, and component build definitions can live under `.tekton` in the source repository. The platform scaffold will retire its shared `build-and-push` pipeline, resolver access, and custom PipelineRun template. [Konflux build workflow](https://konflux-ci.dev/docs/getting-started/) · [OpenShift installation](https://konflux-ci.dev/konflux-ci/docs/installation/install-openshift/)

Developer Hub creates the source and GitOps repositories and registers the source component. Konflux builds and publishes the image to Quay. Image promotion records the published digest in the GitOps repository, and Argo CD reconciles the deployment from that repository. Developer Hub reads deployment status through the Argo CD backend with a read-only account.

Retire the legacy pipeline before installing Konflux and its OpenShift dependencies. During the transition, developers can build and publish images manually. A platform maintainer registers the rendered Argo CD Application through GitOps after a published digest is pinned.

### Consequences

* Konflux supplies a common build and onboarding workflow across OpenShift environments.
* The platform team will operate Konflux and configure its GitLab and Quay integrations.
* Application scaffolding and Dev Spaces are available during the transition. Image publishing and deployment registration require manual steps until their automation is added.

### Confirmation

Before installing Konflux, bootstrap an OpenShift cluster and verify the ApplicationSets skip the retired pipeline component. Scaffold an app and confirm that both GitLab repositories, the catalog component, and its Dev Spaces link exist. Scaffolding should finish with deployment registration pending.

For the Konflux pilot, onboard one scaffolded GitLab repository and confirm that a merge request triggers a build and a merge publishes an image digest to Quay. Promote that digest through a reviewed merge request in the companion GitOps repository and register the Argo CD Application. Verify Argo CD deploys the pinned digest and Developer Hub shows deployment status. [Konflux GitLab onboarding](https://konflux-ci.dev/docs/building/creating-gitlab/)

## Pros and Cons of the Options

### Adopt upstream Konflux for container image builds

* Uses upstream build pipelines and GitLab component onboarding.
* Requires Konflux operations and integration with GitLab and Quay.

### Maintain a software factory-owned Tekton pipeline

* Gives the platform team direct control over tasks and triggers.
* Keeps responsibility for pipeline maintenance, onboarding, and integration code in this repository.

## More Information

This decision supersedes [ADR 0025](0025-cluster-resolver-for-pipeline-and-task-refs.md) and [ADR 0027](0027-cluster-resolver-rbac-for-app-namespaces.md). It also replaces the scaffolder proxy and write permissions described in [ADR 0028](0028-argocd-local-user-and-rhdh-proxy.md).
