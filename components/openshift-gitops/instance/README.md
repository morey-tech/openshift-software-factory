# OpenShift GitOps — Instance

This instance is bootstrapped by Ansible and reconciled by the standalone `openshift-gitops-instance` Application.

## Contents

| File | Purpose |
|------|---------|
| `config.json` | Records the `openshift-gitops` namespace and marks the instance as standalone so Ansible can seed its Application directly |
| `manifests/argocd.yaml` | ArgoCD CR (`software-factory-argocd`) — customized instance configuration |
| `manifests/cluster-role.yaml` | ClusterRole granting Argo CD full cluster management and pod exec access |
| `manifests/oidc-external-secret.yaml` | Syncs the Argo CD client credential from the shared secret store |

## Argo CD Instance Configuration

The `software-factory-argocd` instance is configured with:

- **Aggregated ClusterRoles:** enabled — permissions managed via label-based aggregation
- **Kustomize:** Helm support enabled (`--enable-helm`)
- **SSO:** Direct OIDC configured by Ansible from the selected cluster's identity provider settings
- **RBAC:** Selected OIDC user or group claim values map to `role:admin`, with exec allowed for admins
- **Web terminal:** Pod exec enabled (`bash`, `sh`)
- **Route:** Server route enabled for external access
- **Developer Hub access:** The `rhdh` local user can read application and project status
- **HA:** Disabled (single instance)
- **Monitoring/Prometheus/Grafana:** Disabled

The standalone Application preserves the OIDC configuration, Route hostname,
RBAC policy, and RBAC scopes supplied by Ansible during sync. It applies the
OIDC ExternalSecret, which reads the dedicated `argocd-oidc` JSON entry
from the shared store and writes `software-factory-argocd-oidc` in
`openshift-gitops`. Once ESO reports the ExternalSecret ready, the client
credential is available for browser sign-in.
[Bootstrap guide](../../../ansible/README.md)

For an existing Argo CD instance, publish the `argocd-oidc` entry before
syncing this change. Apply the Terraform profile on ARO. Other providers
publish their own `clientId` and `clientSecret` fields under that key.

## Why `software-factory-argocd`?

The instance cannot be named `openshift-gitops` — that name conflicts with the default instance managed by the operator. The default instance is disabled via the operator's `DISABLE_DEFAULT_ARGOCD_INSTANCE` env var, and this custom instance is used instead.
