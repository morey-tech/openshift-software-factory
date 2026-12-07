# cert-manager — Operator

The `operators` ApplicationSet installs this component by default to supply
the certificate APIs required by GitLab.

## Contents

| File | Purpose |
|------|---------|
| `config.json` | Declares the target namespace (`cert-manager-operator`) for the Argo CD Application |
| `manifests/subscription.yaml` | OLM Subscription for `openshift-cert-manager-operator` from `redhat-operators` |
| `manifests/operator-group.yaml` | Installs the operator in OLM's all-namespaces mode |

## Notes

- **Channel:** `stable-v1`
- **Install plan approval:** Automatic
- **Namespace:** `cert-manager-operator` — the operator runs here; cert-manager controllers run in `cert-manager` (created automatically by the operator)
