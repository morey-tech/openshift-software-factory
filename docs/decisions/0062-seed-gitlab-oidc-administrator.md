---
status: accepted
date: 2026-12-07
---

# Provision a named GitLab administrator for first OIDC sign-in

## Context and Problem Statement

Terraform already selects the Entra user who receives initial OpenShift and
Argo CD administrator access. GitLab bootstraps a local root account and
disables public account registration. The deployer should be able to sign in
to GitLab with the same identity and receive instance administrator access.

## Decision Drivers

- Reuse the existing Terraform, Key Vault, and External Secrets flow.
- Bind the named administrator by immutable Entra object ID.
- Keep the local root credential available for recovery.
- Keep account creation and email-based linking off during OIDC sign-in.

## Considered Options

- Pre-create and bind the selected administrator in the GitLab seed job.
- Create a local account and have the deployer explicitly link it.
- Provision accounts as users sign in through the identity provider.

## Decision Outcome

Pre-create the selected administrator through the GitLab Users API. Terraform
registers the GitLab callback and issues a component-specific password on the
shared Entra app. The `gitlab-oidc` entry carries the provider settings and
bootstrap user's identity. ESO renders the Helm provider and supplies the
identity to the GitOps-managed jobs. The domain init Job applies the optional
provider settings to the GitLab custom resource. The platform init Job finds
or creates the named administrator using the exact provider and Entra object
ID. [GitLab Users API](https://docs.gitlab.com/api/users/#create-a-user) ·
[Entra ID token claims](https://learn.microsoft.com/en-us/entra/identity-platform/id-token-claims-reference)

### Consequences

- GitLab uses the existing Terraform-selected user for first-login admin access.
- A selected user without a directory email needs a contact email in the
  cluster profile. GitLab requires one to create the local account.
- Existing profiles publish the OIDC bundle before syncing the updated jobs.
  Profiles that omit it use local GitLab accounts.
- A conflicting username, email, or root identity binding needs explicit
  resolution. The seed job looks up accounts by provider and external UID.

### Confirmation

Sync GitLab, confirm the platform init Job completes, and sign in through
Entra to verify that the named user can open `/admin`. Confirm the local
root credential can recover the instance and that an unprovisioned Entra
user cannot create an account by signing in.

## Pros and Cons of the Options

### Pre-create and bind the selected administrator

- Gives the selected user named access on the first Entra sign-in.
- Requires GitLab bootstrap to supply a contact email and a stable subject.

### Create a local account and link it manually

- Uses the ordinary GitLab account settings flow.
- Adds a password and linking step for the initial administrator.

### Provision accounts at sign-in

- Can create accounts for many users through the identity provider.
- Requires an account approval and role assignment policy.
