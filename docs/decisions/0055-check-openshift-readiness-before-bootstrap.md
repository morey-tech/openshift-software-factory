---
status: accepted
date: 2026-12-07
---

# Check OpenShift readiness before bootstrap

## Context and Problem Statement

A fresh `nmorey` ARO HCP cluster started on OpenShift `4.22.21` and began
updating to `4.22.22` within two minutes of completing the initial rollout.
ARO manages control plane patch updates within the selected minor version.
Bootstrap can reach the API while OpenShift is still updating the operators
it depends on. How should Ansible decide when to start bootstrap?
[ARO HCP patch updates](https://learn.microsoft.com/en-us/azure/openshift/howto-upgrade-cluster)

## Decision Drivers

* Verify that the selected cluster has converged on its target release before changing it.
* Use the same OpenShift readiness signal across cloud providers.
* Let bootstrap continue when a rollout completes and report the latest status if it stalls.

## Considered Options

* Stop bootstrap if the version check fails on the first attempt.
* Wait for a stable OpenShift version inside the playbook.
* Check the cluster version manually before running bootstrap.

## Decision Outcome

Run read-only cluster pre-checks in Ansible after kubeconfig selection and
before any bootstrap changes. The first check reads `ClusterVersion/version`
and requires `Available=True`, `Progressing=False`, and a completed rollout
for the target release. A stable version passes immediately. Otherwise,
Ansible checks every 30 seconds for about two hours while the version
settles. If the check times out, Ansible reports the last completed version,
target version, and available progress details. The cluster provider
continues to manage updates.
[OpenShift ClusterVersion API](https://docs.redhat.com/en/documentation/openshift_container_platform/4.22/html/config_apis/clusterversion-config-openshift-io-v1)

### Consequences

* The same bootstrap command checks readiness on every OpenShift profile.
* Bootstrap can continue automatically after an update. A stalled update can hold the session open until the timeout.
* An update can still start after the check has passed.

### Confirmation

Verify that the check retries during an active update and that the playbook
continues to bootstrap configuration validation once the target release is
stable. When the retries are exhausted, verify that the playbook stops
before making changes and reports the latest observed progression.

## Pros and Cons of the Options

### Stop on the first failed version check

* Gives immediate feedback and avoids holding a bootstrap session open.
* Requires the operator to choose when to retry.

### Wait for a stable OpenShift version

* Can continue automatically after a successful update.
* Requires a wait policy for updates that can take an hour or stall.

### Check manually

* Lets the operator inspect progress before opening a bootstrap session.
* Depends on each operator remembering to perform the check.

## More Information

The readiness check is part of the bridge from cluster preparation to the
first Argo CD sync. GitOps manages application health and reconciliation
after bootstrap. [Bootstrap boundary](0049-limit-ansible-to-the-gitops-bootstrap.md)
