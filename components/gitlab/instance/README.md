# GitLab instance

The `operands` ApplicationSet deploys GitLab Community Edition in
`gitlab-system`. Check that the installed operator accepts the chart version
pinned in `manifests/gitlab.yaml`. An ARO profile's Terraform apply must publish
`gitlab-services` before the Application can sync its external credentials.
[Managed services decision](../../../docs/decisions/0050-provision-managed-services-for-gitlab.md) · [GitLab Operator releases](https://gitlab.com/gitlab-org/cloud-native/gitlab-operator/-/releases)

## Contents

| Path | Purpose |
| --- | --- |
| `config.json` | ApplicationSet destination |
| `manifests/gitlab.yaml` | GitLab chart version, OpenShift ingress, and service Secret references |
| `manifests/gitlab-services-external-secret.yaml` | Syncs cloud connection settings from the factory secret store |
| `manifests/gitlab-oidc-external-secret.yaml` | Renders the OmniAuth provider and syncs the bootstrap administrator identity |
| `manifests/gitlab-valkey.yaml` | Private TLS service, certificate trust, password generator, network policy, and persistent Valkey StatefulSet |
| `manifests/gitlab-root-password-job.{yaml,sh}` | Generates the initial password for interactive sign-in |
| `manifests/gitlab-domain-init-job.{yaml,sh}` | Sets the apps domain, database endpoints, and optional OIDC provider on the GitLab CR |
| `manifests/gitlab-bootstrap-tokens-job.{yaml,sh}` | Uses GitLab Toolbox to issue the initial platform and Developer Hub PATs |
| `manifests/gitlab-platform-init-job.{yaml,sh}` | Applies instance settings, provisions the OIDC administrator, creates factory groups, and seeds the catalog repository |
| `manifests/kustomization.yaml` | Defines the resource list and generates Job script ConfigMaps |

## External services

For another platform, publish a JSON object under `gitlab-services` in the
backend referenced by `software-factory-secrets`. The ExternalSecret copies
its properties into a Kubernetes Secret of the same name.

| Properties | Expected values |
| --- | --- |
| `postgresHost`, `postgresUser`, `postgresDatabase`, `postgresPassword` | PostgreSQL connection settings. The chart uses port 5432 and requires TLS. The user must be able to install the required extensions and run GitLab migrations. |
| `objectStorage` | A YAML connection document supported by GitLab's consolidated object storage. Create the `gitlab-artifacts`, `gitlab-lfs`, `gitlab-packages`, and `gitlab-uploads` buckets or containers. |

[GitLab external object storage settings](https://docs.gitlab.com/charts/advanced/external-object-storage/) · [GitLab installation requirements](https://docs.gitlab.com/install/requirements/)

## Valkey

Argo CD starts a single Valkey replica before creating the GitLab CR.
GitLab connects over TLS to `gitlab-valkey.gitlab-system.svc` using
the OpenShift service CA. External Secrets Operator generates the
password in `gitlab-valkey-auth` with `refreshPolicy: CreatedOnce`.
The instance saves its append-only file on a 5 GiB PVC. If certificates
or the password are rotated, roll out Valkey and the GitLab workloads
so they load the updated files.
[Valkey decision](../../../docs/decisions/0051-run-gitlab-valkey-on-openshift.md)

## Instance settings

During bootstrap, the platform Job disables public account registration and
Web IDE single-origin fallback through GitLab's application settings API.
Administrators can create or invite accounts. For the Web IDE, users' browsers
need HTTPS access to the extension host, `*.cdn.web-ide.gitlab-static.net`
by default. [GitLab instance settings decision](../../../docs/decisions/0058-configure-gitlab-security-settings-during-bootstrap.md) · [Web IDE extension host](https://docs.gitlab.com/administration/settings/web_ide/)

## OIDC sign-in

ARO profiles with external authentication register the GitLab Route's
`/users/auth/openid_connect/callback` on the cluster's Entra app and issue a
separate GitLab password. Terraform selects the same Entra user as the
OpenShift and Argo CD bootstrap. Set `cluster.bootstrap_admin_email` if the
selected user lacks a directory email or needs a different GitLab contact
address.

Apply the Terraform profile before syncing the updated GitLab Application.
ESO renders the chart's OmniAuth provider from `gitlab-oidc`, and the domain
init Job enables it when the Secret is available. The platform init Job
creates a named GitLab instance administrator and binds it to the Entra
object ID. Sign in with **Microsoft Entra ID** and verify access to
`/admin`. Account creation on sign-in and email-based identity linking are
disabled.
[GitLab OIDC configuration](https://docs.gitlab.com/administration/auth/oidc/) ·
[OIDC administrator decision](../../../docs/decisions/0062-seed-gitlab-oidc-administrator.md)

For another OIDC provider, publish the same `gitlab-oidc` entry when enabling
this integration. It contains `clientId`, `clientSecret`, `issuer`,
`redirectUri`, and an optional `providerName` and `uidField`. Set
`bootstrapAdmin` to a JSON-encoded string containing `externalUid`,
`displayName`, and `email`. Match `externalUid` to the provider's
`uidField`, which defaults to `sub`. Profiles can omit the entry for
local GitLab sign-in.

## Bootstrap credentials

After GitOps reconciles the instance, the root password is available from
`gitlab-initial-root-password`.

```bash
oc get secret gitlab-initial-root-password -n gitlab-system -o jsonpath='{.data.password}' | base64 -d
```

The Toolbox Job issues `gitlab-platform-token` for the platform init Job and
`gitlab-rhdh-token` for Developer Hub. The platform credential expires after
seven days. `job-gitlab-platform-init` reuses existing groups and projects
and seeds the catalog repository while it is empty. The Job uses the
OpenShift tools image for `oc`, `curl`, `jq`, and `git`. Kustomize hashes
the script ConfigMap name. Argo CD recreates the platform Job when that
hash changes its pod template. [ADR-0057](../../../docs/decisions/0057-replace-the-gitlab-platform-job-on-script-changes.md)

The Developer Hub credential expires after 365 days and needs
rotation before then if the profile is kept running. A production profile
also needs a GitLab backup and restore procedure covering the database,
Gitaly persistent volumes, and object storage.
