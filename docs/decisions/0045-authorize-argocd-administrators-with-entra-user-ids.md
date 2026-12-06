---
status: accepted
date: 2026-12-06
---

# Authorize Argo CD administrators with Entra user IDs

## Context and Problem Statement

The ARO reference profile uses the corporate Microsoft Entra tenant for
OpenShift and Argo CD sign-in. The deployer can manage the cluster's Entra
application and read their directory entry. The tenant rejected Terraform's
attempt to create an Argo CD administrator group. The factory needs to grant
its initial operator access and retain an identity model that can grow across
independently managed Azure, AWS, and other OpenShift clusters.

## Decision Drivers

* Retain corporate SSO with the directory permissions available to the deployer.
* Grant Argo CD administration only to explicitly selected identities.
* Keep application RBAC and OpenShift RBAC independently configurable.
* Preserve the provider-neutral bootstrap contract and each cluster's lifecycle.
* Keep a path to shared access management as the reference architecture grows.

## Considered Options

* Authorize an individual Entra user.
* Map an existing Entra group.
* Use a dedicated corporate Entra group.
* Assign an Entra application role.
* Grant a default role to authenticated users.
* Use a separate Entra workforce tenant.
* Broker corporate sign-in through Keycloak.
* Use local Argo CD accounts.

## Decision Outcome

Authorize the initial Argo CD administrator by Entra object ID. Terraform
looks up the signed-in Azure CLI user by default. The profile can pin a user
with `aro.bootstrap_admin_user_object_id`, which also supports service
principal deployments. The profile export gives Ansible the object ID for
Argo CD and the Entra username for the OpenShift `cluster-admin` binding.
This replaces group creation and membership management in
[ADR-0043](0043-store-bootstrap-inputs-with-the-cluster-profile.md).

The existing tenant-specific OIDC issuer validates the identity. Argo CD
compares the Entra ID token's immutable `oid` claim against the exported
directory object ID. It requests the OAuth `profile` scope and checks
`oid` and `groups` for RBAC. The shared default role stays empty. The Ansible
interface accepts user or group claim values independently of the issuer.
[Microsoft Entra ID token claims](https://learn.microsoft.com/en-us/entra/identity-platform/id-token-claims-reference) · [Argo CD RBAC scopes](https://argo-cd.readthedocs.io/en/stable/operator-manual/rbac/#using-sso-usersgroups)

### Consequences

* The factory can bootstrap an administrator with a user lookup and existing app permissions.
* The OpenShift console and Argo CD continue using the profile's existing Entra application and Key Vault credential.
* Operator changes require updating the selected identity, regenerating the profile export, and rerunning bootstrap. Pin the identity when different deployers apply the same profile.
* A shared group or application role scales better once a team manages access to multiple services or clusters.

### Confirmation

Verify the ARO plan has no directory group or membership actions. Export the
applied profile and verify that bootstrap maps the object's `oid` in the
Argo CD policy and preserves RBAC scopes across GitOps sync. After deployment,
sign in as the chosen user and an unmapped user to verify their permissions.
Check the OpenShift administrator binding separately.

## Pros and Cons of the Options

### Authorize an individual Entra user

* The tenant already issues a stable `oid` that Terraform can read. Corporate SSO and policy continue to apply.
* Each profile owns its own list. Adding, removing, or rotating operators across several profiles requires per-profile updates.

### Map an existing Entra group

* A group with the intended admin roster can be mapped by object ID without directory writes. Its owners can manage membership centrally.
* Ordinary corporate group membership may grant access too broadly. Large memberships can also trigger group-claim overage and omit the group list from the token. [Group claims and token limits](https://learn.microsoft.com/en-us/entra/identity/hybrid/connect/how-to-connect-fed-group-claims)

### Use a dedicated corporate Entra group

* A directory team can provision the group and delegate membership management. An administrative unit can scope delegated permissions inside the same tenant.
* Corporate approval and a group owner are required. The current deployer lacks the permission to create the group. [Microsoft Entra administrative units](https://learn.microsoft.com/en-us/entra/identity/role-based-access-control/administrative-units)

### Assign an Entra application role

* A role such as `ArgoCD.Admin` grants application-specific access via the token's `roles` claim. The enterprise application can assign it directly to users.
* The deployer needs permission to manage role definitions and assignments. Portal delegation and Terraform's Graph permissions need to be verified separately. The reference profile currently shares the app with the OpenShift console. [Application roles](https://learn.microsoft.com/en-us/entra/identity-platform/howto-add-app-roles-in-apps) · [Enterprise application assignments](https://learn.microsoft.com/en-us/entra/identity/enterprise-apps/assign-user-or-group-access-portal)

### Grant a default role to authenticated users

* A narrow default role can provide common read access where every eligible user should see the same resources.
* The current app allows sign-in without explicit app assignment. A default admin role would grant administration to every eligible sign-in. Argo CD applies default-role grants to every authenticated user, and per-user deny rules cannot override them. [Argo CD default policy](https://argo-cd.readthedocs.io/en/stable/operator-manual/rbac/#default-policy-for-authenticated-users)

### Use a separate Entra workforce tenant

* An approved factory tenant provides independent ownership of users, groups, roles, and applications. B2B guests can use their corporate credentials when both tenants' policies allow collaboration.
* A second directory adds governance and account lifecycle work. Moving Argo CD alone would require its own OIDC app and credential alongside the existing OpenShift app. [Microsoft Entra tenant isolation](https://learn.microsoft.com/en-us/entra/architecture/secure-multiple-tenants) · [B2B cross-tenant access](https://learn.microsoft.com/en-us/entra/external-id/cross-tenant-access-settings-b2b-collaboration)

### Broker corporate sign-in through Keycloak

* Keycloak can use corporate Entra for SSO and issue factory-managed groups and roles to Argo CD and other services. One shared broker can serve clusters across clouds and on premises.
* Entra still needs an approved registration for the broker. The factory would operate a critical service with a database, TLS, availability, upgrade, and recovery requirements. [Keycloak identity brokering](https://www.keycloak.org/docs/latest/server_admin/index.html#_identity_broker) · [Keycloak Operator deployment](https://www.keycloak.org/operator/basic-deployment)

### Use local Argo CD accounts

* A local admin account can provide recovery access during an issuer outage if explicitly enabled and protected.
* Local human accounts need separate credentials and per-instance lifecycle management. [Argo CD local users](https://argo-cd.readthedocs.io/en/stable/operator-manual/user-management/#local-usersaccounts-v15)

## More Information

Keycloak is a strong candidate when the reference architecture serves multiple
factory applications or clusters that need a shared set of teams and roles.
Evaluate operating one broker on the management cluster with a stable issuer
URL that survives workload cluster replacement. Before adopting it, verify
corporate app approval, role mapping, database backup and restore, and an
operator recovery path that can bootstrap the management cluster while the
broker is unavailable.
