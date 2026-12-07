---
status: accepted
date: 2026-12-07
---

# Run Quay and Clair with fixed replica counts

## Context and Problem Statement

During the December 7 `nmorey` rollout, the Quay Operator's horizontal pod
autoscalers scaled the registry from 2 to 18 replicas and Clair from 2 to 10.
The Quay memory target was 90% of the `2 GiB` request per replica, or
`1.8 GiB`. Each new replica added a `2 GiB` scheduling request during
startup. Two Azure Red Hat OpenShift workers stopped renewing their
kubelet leases soon after the scale-up. How should the factory limit
registry and scanner startup load while keeping both services available?
[Kubernetes HPA algorithm](https://kubernetes.io/docs/concepts/workloads/autoscaling/horizontal-pod-autoscale/#algorithm-details)

## Decision Drivers

* Keep Quay and Clair startup predictable on a newly provisioned cluster.
* Keep the registry and vulnerability scanning available through routine pod restarts.
* Manage replica counts declaratively through Argo CD and the Quay Operator.

## Considered Options

* Use the Quay Operator's default autoscalers.
* Use custom autoscalers with lower ceilings and measured targets.
* Set fixed replica counts for Quay and Clair.

## Decision Outcome

Set `overrides.replicas: 2` for both Quay and Clair in the shared
`QuayRegistry` and set `horizontalpodautoscaler.managed: false`. The Quay
Operator still manages both Deployments, and the requests from
[ADR-0030](0030-quay-resource-overrides-for-demo-cluster.md) still apply.
Measure per-pod startup and steady-state memory under representative
pipeline load before reintroducing autoscaling.
[Red Hat Quay replica configuration](https://docs.redhat.com/en/documentation/red_hat_quay/3/html/red_hat_quay_operator_features/backing-up-and-restoring-intro#scale-down-quay-deployment)

### Consequences

* The registry and scanner reserve a predictable amount of CPU and memory at startup.
* Registry throughput and scan concurrency are bounded by the two replicas per component.

### Confirmation

After Argo CD syncs `quay-instance`, verify that the operator removed both
autoscalers, both Deployments reach `2/2` ready, and the `QuayRegistry`
reports `Available=True`. Monitor worker readiness, per-pod working-set
memory, and OS disk queues during startup and during image pushes, pulls,
and vulnerability scans.

## Pros and Cons of the Options

### Operator-managed autoscalers

* Adjust capacity automatically within the operator's default replica ranges.
* High per-pod memory during startup can repeatedly trigger scale-up and increase total demand.

### Custom autoscalers

* Can use lower ceilings, slower scale-up, and targets based on measured usage.
* Require measured demand and extra GitOps resources for each scaled Deployment.

### Fixed replica counts

* Use the Quay Operator's native replica overrides.
* Require a configuration change to increase throughput when sustained load grows.

## More Information

The Quay HPA events recorded `2 → 3 → 4 → 7 → 11 → 18` between 02:34:59
and 02:37:29 UTC. Every increase after reaching two cited memory
utilization. Clair reached ten replicas at 02:35:59 UTC. The two workers
stopped renewing their leases at 02:37:48 and 02:37:54 UTC. Azure Monitor
recorded OS disk utilization at 100% during rollout and OS disk queue
depth above 1,700 on both affected workers at 02:40 UTC. Azure boot logs
reported kernel tasks blocked for over 122 seconds. This sequence supports
reducing concurrent startup load. The underlying disk stall still needs
diagnosis.
[Azure VM metrics](https://learn.microsoft.com/en-us/azure/azure-monitor/reference/supported-metrics/microsoft-compute-virtualmachines-metrics) · [ARO worker sizing investigation](0053-size-nmorey-aro-workers-for-factory-workloads.md)
