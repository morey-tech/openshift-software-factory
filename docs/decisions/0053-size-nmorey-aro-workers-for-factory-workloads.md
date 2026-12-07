---
status: accepted
date: 2026-12-07
---

# Size nmorey ARO workers for factory workloads

## Context and Problem Statement

The original `nmorey` ARO worker pool used `Standard_D4s_v6` in Canada
Central, availability zone 1. During factory rollout, Quay pods triggered
scale-ups and some replacement workers stopped reporting kubelet status.
ARO replaced the unhealthy workers. The resulting pod rescheduling
interrupted Valkey disk attachment and delayed GitLab and cert-manager.

Which VM size gives the fresh cluster enough CPU and memory headroom for
factory startup and normal operation, and how many workers should the
pool keep available during a drain or repair?

## Decision Drivers

* Fit GitLab, Quay, and the supporting operators while they initialize together.
* Provide headroom for kubelet and system workloads during image pulls and application startup.
* Leave enough capacity for the factory when one worker is unavailable.
* Keep sizing under the individual cluster profile's control.
* Evaluate worker stability and compute cost after deployment.

## Considered Options

* Keep `Standard_D4s_v6` and increase worker count.
* Use `Standard_D8s_v6` for a larger balanced worker.
* Choose a memory-optimized worker with a higher memory-to-CPU ratio.

## Decision Outcome

Use `Standard_D8s_v6` for `nmorey`'s `np-1` worker pool on the fresh ARO
deployment. It supplies 8 vCPUs and 32 GiB, up from 4 vCPUs and 16 GiB.
The ratio stays at 4 GiB per vCPU because both CPU and memory were under
pressure during rollout. The cluster owner selects the instance type in
the profile's `cluster.worker_pools` settings. ARO fixes the VM size at
node pool creation.
[Azure Dsv6 sizes](https://learn.microsoft.com/en-us/azure/virtual-machines/sizes/general-purpose/dsv6-series) · [ARO node pool properties](https://learn.microsoft.com/en-us/azure/openshift/howto-create-hosted-node-pool#node-pool-properties-reference)

Set `min_replicas = 3` and `max_replicas = 8` for this pool. During a drain
or repair of one worker, the pool at its minimum has two workers left
with 16 vCPUs and 64 GiB before system reservations. A minimum of two
leaves one worker with 8 vCPUs and 32 GiB, the same nominal capacity as
the two original workers where Quay pods were pending before GitLab
finished rolling out. Three is the initial minimum for the full factory.

### Consequences

* Both the schedulable CPU and memory budgets grow per worker.
* Higher per-worker cost and a third baseline worker increase the pool's minimum compute cost.
* The larger size addresses the measured capacity shortage. The exact
  trigger for the kubelet heartbeat failures remains unresolved.

### Confirmation

Verify the fresh pool uses `Standard_D8s_v6` in Canada Central zone 1
and autoscaling from three to eight workers.
During GitLab and Quay startup and after both stabilize, check worker
readiness and kubelet leases, actual CPU and available memory, and
requests against allocatable resources. Check for pending pods, recurring
node replacements, and volume attach delays. Compare Quay's memory
utilization with its resource requests before revisiting the ratio. Once
both services are stable, verify that they stay healthy and rescheduled
pods become ready when a single worker is drained from a three-worker pool.

## Pros and Cons of the Options

### More Standard_D4s_v6 workers

* Increases total pool capacity and spreads it across smaller workers.
* Leaves the same per-worker resource budget during startup bursts.

### Standard_D8s_v6

* Increases per-worker CPU and memory together.
* Increases per-worker cost and the impact of a single worker outage.

### Memory-optimized workers

* Provide more memory per vCPU for workloads held back by memory.
* At a fixed vCPU count, the extra memory still leaves the same CPU budget.

## More Information

### Investigation on 2026-12-06 and 2026-12-07 UTC

| Signal | Observation |
| --- | --- |
| Node pool configuration | The ARM node pool reported auto-repair enabled and autoscaling from 2 to 8 workers. The original and replacement VMs reported `Standard_D4s_v6` in zone 1. |
| Scale-up events | Pending Quay pods triggered scale-ups from 2 to 3 at 22:59:58 UTC, 3 to 4 at 23:07:41 UTC, and 4 to 5 at 23:45:06 UTC on December 6. |
| Scheduler reservations | The two original workers had CPU requests of 3,368 and 3,497 millicores, or 96% and 99% of their 3,500 allocatable millicores. Their measured CPU use was 328 and 348 millicores in a separate snapshot. Quay pods reported insufficient CPU and memory. |
| Quay scaling | The Quay app autoscaler reported seven replicas and memory utilization at 206% of requests against a 90% target. Each app replica requested 500 millicores and 2 GiB. |
| Azure eligibility | Azure listed `Standard_D8s_v6` as eligible for the subscription in Canada Central zone 1. Regional and Dsv6-family quotas each showed 20 of 350 vCPUs in use. |

### VM pressure and heartbeat timeline

Azure Monitor recorded the following one-minute samples on replacement
worker `cluster-np-1-7sj92-fxprt` on December 7. CPU is the interval
average. Available memory is the interval minimum, converted to MiB.
[Azure VM metrics reference](https://learn.microsoft.com/en-us/azure/azure-monitor/reference/supported-metrics/microsoft-compute-virtualmachines-metrics)

| UTC sample | CPU | Available memory | Kubernetes event in the interval |
| --- | --- | --- | --- |
| 01:24 | 71.57% | 5,076 MiB | |
| 01:27 | 98.38% | 573 MiB | |
| 01:30 | 99.32% | 439 MiB | `NodeNotReady` at 01:30:33 |
| 01:32 | 99.33% | 365 MiB | |
| 01:33 | 99.36% | 376 MiB | `NodeReady` at 01:33:10 |
| 01:36 | 95.73% | 616 MiB | `NodeNotReady` at 01:36:04 |
| 01:37 | 34.39% | 14,072 MiB | |
| 01:39 | 39.46% | 2,221 MiB | `NodeNotReady` at 01:39:40 |

Kubernetes marked workers `Unknown` with the reason `NodeStatusUnknown`
and the message “Kubelet stopped posting node status.” The Azure
Activity Log recorded VM deletions by the `nmorey-cluster-api-azure`
managed identity after heartbeat loss. These examples show the
replacement sequence. [ARO node pool management](https://learn.microsoft.com/en-us/azure/openshift/howto-manage-hosted-node-pools) · [Azure Activity Log CLI](https://learn.microsoft.com/en-us/cli/azure/monitor/activity-log#az-monitor-activity-log-list)

| Worker suffix | Node marked unready (UTC) | Azure VM deleted (UTC) | Deletion correlation ID |
| --- | --- | --- | --- |
| `gv8s6` | 01:06:22 | 01:14:36 | `5bb863bd-0a42-4b92-b95e-019c4ec29461` |
| `5mzxl` | 01:12:33 | 01:21:23 | `68626d17-102c-4eb2-b9bb-01132a512e34` |

The pressure samples overlapped heartbeat failures, and the worker also
lost contact after CPU use fell. The comparison supports giving the pool
more headroom while leaving the underlying kubelet failure open.

### Evidence collection commands

Use these read-only checks to repeat the investigation on a fresh
deployment. Set `WORKER` to the node under investigation and
`WORKER_VM_ID` to its Azure VM resource ID.

```bash
oc get events -A --field-selector reason=TriggeredScaleUp --sort-by='.lastTimestamp'
oc get events -A --field-selector reason=NodeNotReady --sort-by='.lastTimestamp'
oc describe node "$WORKER"
oc adm top nodes
oc -n quay-operator get hpa registry-quay-app -o yaml

az monitor metrics list --resource "$WORKER_VM_ID" \
  --metric 'Percentage CPU' 'Available Memory Bytes' \
  --interval PT1M --aggregation Average Minimum

az monitor activity-log list --resource-group nmorey-managed --offset 2h \
  --query "[?operationName.value=='Microsoft.Compute/virtualMachines/delete' && status.value=='Succeeded'].{time:eventTimestamp,resource:resourceId,correlation:correlationId}"
```
