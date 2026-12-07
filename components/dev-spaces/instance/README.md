# Dev Spaces — Instance

This folder is managed by the `operands` ApplicationSet.

## Contents

| File | Purpose |
|------|---------|
| `config.json` | Declares the target namespace (`openshift-devspaces`) for the Argo CD Application |
| `manifests/kustomization.yaml` | Kustomize overlay targeting `openshift-devspaces` namespace |
| `manifests/checluster.yaml` | CheCluster CR — core Dev Spaces configuration |
| `manifests/external-secret.yaml` | Syncs the gateway's OIDC client ID and password |
| `manifests/vscode-editor-configurations.yaml` | ConfigMap with VS Code editor settings and recommended extensions |

## Gateway sign-in

On ARO HCP with direct OIDC, the Dev Spaces gateway signs users in with the
same Entra app as the OpenShift console and Argo CD. The gateway uses its own
`https://devspaces.<apps-domain>/oauth/callback` redirect and client password.
External Secrets syncs `clientId` and `clientSecret` from the
`devspaces-oidc` JSON entry into the Kubernetes Secret that the gateway reads
as environment variables.

Entra can omit `email` even when the gateway requests it. The ARO profile
adds `emailClaim: preferred_username` to the same credential bundle so
OAuth2 Proxy can create its session using the username claim OpenShift
already maps. For an existing ARO cluster, apply Terraform and wait for the
`emailClaim` key to appear in the Kubernetes Secret before syncing the
updated CheCluster. The gateway reads the setting when its pod starts.
[Dev Spaces OIDC claim decision](../../../docs/decisions/0061-configure-dev-spaces-oidc-email-claim.md)

Configure Dev Spaces access rules through `CheCluster.spec.networking.auth.advancedAuthorization`.
OpenShift RBAC controls what users can do in workspace projects.
[Red Hat Dev Spaces access controls](https://docs.redhat.com/en/documentation/red_hat_openshift_dev_spaces/3.29/secure-con_security_best_practices)

For another direct OIDC provider, register a confidential client, allow its
audience on the OpenShift API server, and publish the same JSON keys in the
factory secret backend. Leave the `devspaces-oidc` entry absent on clusters
that use built-in OpenShift OAuth so the operator supplies its own gateway
credentials. Direct OIDC providers that supply `email` can omit the optional
`emailClaim` override.

External Secrets refreshes the Kubernetes Secret hourly. During credential
rotation, wait for it to sync and then restart the gateway pods to load the
updated environment variables.
[External OIDC in Dev Spaces](https://docs.redhat.com/en/documentation/red_hat_openshift_dev_spaces/3.30/install-proc_installing_dev_spaces_on_openshift_with_keycloak_as_oidc)

## CheCluster Configuration

Key settings in `checluster.yaml`:

- **Plugin registry:** Open VSX (`https://open-vsx.org`)
- **Workspace limits:** Unlimited per user and per cluster
- **Storage:** `per-workspace` PVC strategy with 5Gi per workspace
- **Persistent home** preserves `/home/user` on each workspace's PVC across stop and start.

Reference: [CheCluster Custom Resource Fields](https://docs.redhat.com/en/documentation/red_hat_openshift_dev_spaces/3.24/html/administration_guide/configuring-devspaces#checluster-custom-resource-fields-reference)

## VS Code Editor Configurations

The `vscode-editor-configurations` ConfigMap is deployed to `openshift-devspaces` and automatically replicated to all user workspace namespaces by the DevWorkspace controller. It configures:

- Roo Code auto-import settings path
- Recommended extensions (Roo Code, Markdown All in One, OpenShift Connector)

Reference: [Editor Configurations for VS Code](https://docs.redhat.com/en/documentation/red_hat_openshift_dev_spaces/3.25/html/administration_guide/configuring-visual-studio-code#editor-configurations-for-microsoft-visual-studio-code)
