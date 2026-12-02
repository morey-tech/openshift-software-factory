# developer-hub — instance

This folder is managed by the `operands` ApplicationSet.

## Contents

- `config.json` — declares the Argo CD Application name and target namespace
- `*.yaml` — Kubernetes manifests for this component's instance

Developer Hub loads the GitLab-hosted [Quarkus template](../../../catalog/README.md). It publishes the source and GitOps repositories and registers the source component in the catalog. The Argo CD plugin reads deployment status after a maintainer registers the app through GitOps.
