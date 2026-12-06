---
status: accepted
date: 2026-12-06
---

# Store bootstrap inputs with the cluster profile

[ADR-0045](0045-authorize-argocd-administrators-with-entra-user-ids.md)
supersedes the Entra group provisioning and authorization described here.
Bootstrap still reads the selected profile's export and uses the pull secret
and API certificate defaults in this record.

## Context and Problem Statement

Ansible already selects a cluster by profile and reads its kubeconfig and
Terraform bootstrap export. ARO bootstrapping also required command-line
inputs for the Argo CD administrator groups, pull-secret path, and API
certificate verification. How should these settings be supplied on repeat runs?

## Decision Drivers

* Keep bootstrap invocations specific to one cluster.
* Record administrator groups with the cluster they control.
* Use the kubeconfig's certificate trust on ARO by default.
* Keep the Red Hat pull secret in a local file.

## Considered Options

* Provision the administrator group with Terraform and use profile defaults.
* Use a directory-managed group and pass the bootstrap settings on each invocation.

## Decision Outcome

Terraform provisions the Entra security group `<cluster-name>-argocd-admins`
alongside the Entra app and manages the bootstrap user's membership in that
group. With Azure CLI user authentication, the bootstrap user is the
Terraform caller. The profile can specify an Entra user object ID for
automation. Terraform exports the group's object ID and the user's
principal name. Ansible uses the ID for Argo CD RBAC and binds the user to
OpenShift `cluster-admin`.
Ansible verifies the ARO API certificate by default and uses a profile-local
pull-secret file or the shared file in `terraform/`. The selected profile
supplies the usual inputs through `--limit`. [Profile selection](0039-select-ansible-targets-by-cluster-profile.md) · [ARO preparation order](0042-prepare-aro-clusters-during-bootstrap.md)

### Consequences

* The group follows the ARO profile's Terraform lifecycle.
* The Terraform principal needs permission to create Entra security groups and manage the bootstrap user's membership.
* Group membership changes take effect through Entra sign-in.
* Inventory variables and environment overrides support explicit operator choices.

### Confirmation

Plan an ARO profile with external authentication enabled and verify it
provisions one dedicated security group and a bootstrap membership. After
applying and exporting the profile, verify Ansible reads the group ID and
username, applies the OpenShift role binding, and enables API certificate
verification when invoked with only the profile limit.

## Pros and Cons of the Options

### Provision the administrator group with Terraform and use profile defaults

* Reuses one profile selection across bootstrap runs.
* Gives each cluster a dedicated group that follows the profile lifecycle.

### Use a directory-managed group and pass the bootstrap settings on each invocation

* Lets a directory-managed group be shared across clusters.
* Requires operators to look up and pass the same settings each time.
