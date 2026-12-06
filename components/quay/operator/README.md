# Quay — Operator

This folder is managed by the `operators` ApplicationSet.

## Contents

| File | Purpose |
|------|---------|
| `config.json` | Declares the target namespace (`quay-operator`) for the Argo CD Application |
| `manifests/subscription.yaml` | OLM Subscription for the `quay-operator` from `redhat-operators` |
| `manifests/operator-group.yaml` | `OperatorGroup` scoped to the `quay-operator` namespace |

## Notes

- **Channel** is pinned to `stable-3.18` for fresh installations on OpenShift 4.22. [Red Hat operator life cycles](https://access.redhat.com/support/policy/updates/openshift_operators)
- **Install plan approval:** Automatic
- **Namespace:** `quay-operator` — created automatically by Argo CD (`CreateNamespace=true`)
- The local manifests are based on the [Red Hat GitOps catalog](https://github.com/redhat-cop/gitops-catalog/tree/main/quay-operator/operator/base).
