# OpenShift GitOps — Instance

This instance is bootstrapped by Ansible and reconciled by the standalone `openshift-gitops-instance` Application.

## Contents

| File | Purpose |
|------|---------|
| `config.json` | Records the `openshift-gitops` namespace and marks the instance as standalone so Ansible can seed its Application directly |
| `manifests/argocd.yaml` | ArgoCD CR (`software-factory-argocd`) — customized instance configuration |
| `manifests/cluster-role.yaml` | ClusterRole granting Argo CD full cluster management and pod exec access |
| `manifests/cluster-admins-group.yaml` | OpenShift Group with `admin` user for ArgoCD RBAC |
| `manifests/cluster-role-binding.yaml` | ClusterRoleBinding granting `cluster-admins` group the `cluster-admin` role |

## ArgoCD Instance Configuration

The `software-factory-argocd` instance is configured with:

- **Aggregated ClusterRoles:** enabled — permissions managed via label-based aggregation
- **Kustomize:** Helm support enabled (`--enable-helm`)
- **SSO:** Dex with OpenShift OAuth integration
- **RBAC:** `cluster-admins` group mapped to `role:admin`, exec allowed for admins
- **Web terminal:** Pod exec enabled (`bash`, `sh`)
- **Route:** Server route enabled for external access
- **Developer Hub access:** The `rhdh` local user can read application and project status
- **HA:** Disabled (single instance)
- **Monitoring/Prometheus/Grafana:** Disabled

## Why `software-factory-argocd`?

The instance cannot be named `openshift-gitops` — that name conflicts with the default instance managed by the operator. The default instance is disabled via the operator's `DISABLE_DEFAULT_ARGOCD_INSTANCE` env var, and this custom instance is used instead.
