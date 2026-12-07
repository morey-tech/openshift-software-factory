# GitLab — Operator

This folder is managed by the `operators` ApplicationSet.

## Contents

| File | Purpose |
|------|---------|
| `config.json` | Declares the target namespace (`gitlab-system`) for the Argo CD Application |
| `manifests/operator-group.yaml` | `OperatorGroup` scoped to the `gitlab-system` namespace |
| `manifests/subscription.yaml` | OLM Subscription for `gitlab-operator-kubernetes` from the built-in `community-operators` catalog |
| `manifests/kustomization.yaml` | Kustomize resource list |

The GitLab Operator uses OpenShift's built-in community catalog. The `3.6.3` bundle advertises OpenShift compatibility through `4.22`. [ADR-0056](../../../docs/decisions/0056-use-the-built-in-community-catalog-for-gitlab.md)

## Notes

- **Channel:** `stable`
- OLM automatically approves install plans. [ADR-0021](../../../docs/decisions/0021-automatic-installplan-approval-for-gitlab-operator.md)
- **OLM install is experimental** — GitLab does not provide support for OLM-deployed instances; see [GitLab operator installation docs](https://docs.gitlab.com/operator/installation/?tab=OpenShift)
- **Dependency:** The GitLab Operator requires the cert-manager `Issuer` API. The operators ApplicationSet installs [cert-manager](../../cert-manager/README.md). The GitLab Operator retries reconciliation while that API becomes available.
