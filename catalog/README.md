# Developer Hub Catalog

The [Quarkus Web Application template](templates/quarkus-web-template/template.yaml) is seeded into the GitLab catalog repository during platform bootstrap. It publishes a Quarkus source repository with a Dev Spaces devfile and a companion `-gitops` repository with Kustomize manifests and an Argo CD Application. Developer Hub also registers the source component in the catalog.

The [GitOps skeleton README](templates/quarkus-web-template/gitops-skeleton/README.md) describes how to pin a published image digest and register the Application. [ADR 0033](../docs/decisions/0033-use-konflux-for-container-image-builds.md) defines how Konflux fits into the build workflow.

The bootstrap seed runs when the `software-factory` group is first created. An existing GitLab catalog needs a separate template update to pick up these changes.
