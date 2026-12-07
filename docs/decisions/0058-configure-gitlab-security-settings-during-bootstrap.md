---
status: accepted
date: 2026-12-07
---

# Configure GitLab security settings during bootstrap

## Context and Problem Statement

GitLab presents two instance warnings after a fresh factory deployment.
Public visitors can request accounts, and the Web IDE can serve extension
assets on the same origin as the GitLab application when its extension
host is unreachable. The factory needs a consistent account policy and
origin isolation during initial setup.
[GitLab account restrictions](https://docs.gitlab.com/administration/settings/sign_up_restrictions/) · [GitLab Web IDE extension host](https://docs.gitlab.com/administration/settings/web_ide/)

## Decision Drivers

* Leave account provisioning to GitLab administrators.
* Preserve browser origin isolation for Web IDE assets.
* Apply and verify the settings through the existing GitOps bootstrap Job.

## Considered Options

* Apply the settings through the GitLab application settings API during the platform seed.
* Set the options manually in GitLab's Admin area after every install.

## Decision Outcome

Use the existing platform-init Job's administrator token to set
`signup_enabled` and `vscode_extension_marketplace_single_origin_fallback_enabled`
to `false` through the application settings API. The Job reads both fields
back over HTTPS before it proceeds to the group and catalog setup. This
runs on fresh instances and on reruns with an existing catalog.
[GitLab application settings API](https://docs.gitlab.com/api/settings/#update-application-settings) · [Platform seed Job](0024-gitlab-group-init-job-for-bootstrap.md)

### Consequences

* Administrators can create or invite users to the instance.
* Web IDE assets require the browser to reach a separate extension host. The GitLab CDN is the default host for the connected factory.
* GitLab persists the values in its database. The Job reapplies them when it reruns with a valid bootstrap token.

### Confirmation

After GitOps sync, confirm that `job-gitlab-platform-init` completes and
reports that it verified the settings. Verify both fields are `false`
through the application settings API or the corresponding options in
**Admin → Settings → General**. Open a project's Web IDE from a user's
browser and confirm that it loads assets from the extension host.

## Pros and Cons of the Options

### Apply from the platform seed

* Applies consistent defaults across fresh cluster profiles with the administrator credential already available to the Job.
* Requires GitLab's authenticated application settings API to be available during bootstrap.

### Use the Admin area manually

* Lets the administrator choose the settings at installation time.
* Requires a repeatable manual step for every new instance.
