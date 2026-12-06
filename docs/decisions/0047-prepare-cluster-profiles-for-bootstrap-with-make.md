---
status: accepted
date: 2026-12-06
---

# Prepare cluster profiles for bootstrap with Make

## Context and Problem Statement

Terraform apply, temporary kubeconfig generation, and the Ansible bootstrap
export are separate operations on the same profile. The exported settings
and access files belong to a specific deployment. The pull secret is an
operator input that can be used again on a replacement cluster.

## Decision Drivers

* Keep infrastructure operations and access files scoped to one profile.
* Generate bootstrap artifacts only after Terraform apply succeeds.
* Preserve an explicit operator handoff before Ansible bootstraps the cluster.
* Clean up stale generated profile files after successful teardown.

## Considered Options

* Provide a Make target that prepares a profile and prints the next command.
* Require operators to run each preparation target individually.
* Invoke Ansible from the Terraform deployment target.

## Decision Outcome

Use `cluster.<profile>.deploy` to run `apply`, request the profile's
kubeconfig, and export `bootstrap.json` in order. The target prints the
Ansible command with the corresponding inventory limit. The individual
targets remain available for retries and refreshes.

After a successful ARO `destroy`, remove the profile's standard kubeconfig,
bootstrap export and temporary export files, generated hosts snippet, and
saved Terraform plans. Retain the operator's inputs, including the pull
secret. [Cluster profile lifecycle](0038-isolate-terraform-state-per-cluster.md)

### Consequences

* Operators can review the Terraform apply and start Ansible independently.
* A failure stops the deployment sequence at the failed step.
* The next deployment can reuse the profile configuration and pull secret.

### Confirmation

Verify the deploy target creates the files for the selected profile and prints
the matching Ansible limit. Verify an apply failure stops artifact generation.
Verify a failed destroy preserves artifacts and a successful destroy removes
only the selected profile's generated handoff files and plans.

## Pros and Cons of the Options

### Provide a Make target that prepares a profile and prints the next command

* One command prepares the cluster and its local bootstrap inputs.
* Ansible still requires a separate operator invocation.

### Require operators to run each preparation target individually

* Each step can be run or retried on its own.
* The operator must supply the same profile repeatedly in the correct order.

### Invoke Ansible from the Terraform deployment target

* A single invocation can start both provisioning and bootstrap.
* Terraform deployment would also require Ansible and cluster API connectivity.
