---
status: accepted
date: 2026-12-06
---

# Prepare ARO clusters during bootstrap

## Context and Problem Statement

An ARO cluster can serve the API before its OpenShift console is available.
The console operator needs an Entra client credential, and External Secrets
Operator (ESO) needs access to Red Hat operator images on a fresh cluster.
How should bootstrap supply the credentials in the order they are needed?

## Decision Drivers

* Start bootstrap with a reachable API and a profile kubeconfig.
* Configure operator image access before installing operators.
* Keep provider-specific preparation out of the shared operator tasks.
* Use the existing Key Vault workload identity to sync the console credential.

## Considered Options

* Seed the pull secret before ESO and sync the console credential through ESO.
* Seed both secrets directly before installing operators.
* Run separate Make targets before invoking Ansible.

## Decision Outcome

For an ARO profile with external authentication, Ansible binds the Entra
bootstrap user from Terraform to OpenShift `cluster-admin`. Ansible also
seeds `kube-system/additional-pull-secret` from
the operator's local Red Hat pull-secret file if the cluster needs one. This
gives the cluster access to the catalog and images needed to run ESO. The ARO
HCP creation API does not expose a pull-secret property. [ARO HCP cluster creation](https://learn.microsoft.com/en-us/azure/openshift/howto-create-custom-hosted-cluster#cluster-resource-properties) · [ARO HCP additional pull secrets](https://learn.microsoft.com/en-us/azure/openshift/howto-add-pull-secrets)

After installing ESO, Ansible applies an ExternalSecret for the configured
console credential. ESO reads it from the profile's Key Vault through the
shared store and writes the Secret to `openshift-config`. The play then
continues to OpenShift GitOps. [Bootstrap contract](0035-define-the-software-factory-bootstrap-contract.md)

### Consequences

* The operator supplies a local file for the initial pull secret. Later runs preserve an existing pull secret.
* Ansible passes the console credential reference to ESO, which refreshes the Secret from Key Vault.
* The console Secret uses ESO's orphan policy so factory teardown can remove its synchronization without deleting the credential.

### Confirmation

Run bootstrap against a fresh ARO profile. Verify that the console operator
becomes available, the additional pull secret exists, and the operators reach
their ready conditions. Rerun bootstrap with the existing pull secret to
verify it is preserved. Verify that selecting a profile on another platform
skips the ARO tasks.

## Pros and Cons of the Options

### Seed the pull secret before ESO and sync the console credential through ESO

* Orders prerequisite changes before the operators that need them.
* Keeps the console credential synchronized using the cluster's workload identity.

### Seed both secrets directly before installing operators

* Makes console sign-in independent of ESO installation.
* Requires the Ansible controller to read the console credential from Key Vault and rerun the task after rotation.

### Run separate Make targets before invoking Ansible

* Supports preparing or repairing individual prerequisites on demand.
* Requires the operator to run each step in the correct order before bootstrapping.
