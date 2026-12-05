# Review drift before a control-plane upgrade

An upgrade plan should isolate the requested OpenShift version change. An
upstream 4.20-to-4.21 plan included unrelated changes:

| Changes | Cause | Configuration change |
| --- | --- | --- |
| 19 tag-only updates | Organizational tags existed in Azure but were absent from the profile | Declare the existing tags in the cluster profile; preserve the node pool's distinct tag set |
| 1 cluster update | The intended version change also proposed removing tags | Declare the tags so the cluster request changes only the intended version |
| 2 Entra updates | Broad module dependencies deferred the deployer's object ID lookup; redirect URLs also depended on the changing cluster response | Use value dependencies and the independent endpoint lookup |

The large block of removed fields under `azapi_resource.hcp_cluster.output` is a
computed response becoming unknown. It does not mean Terraform is deleting those
settings. Inspect `body`, `tags`, and the other configurable attributes to see
what the resource request actually changes. Do not copy service status fields
into the request body to eliminate an output diff.

## Organizational tags

Use the existing `tags` input to declare the tags that belong on the resources.
For example:

```hcl
tags = {
  app-code      = "YOUR-APP"
  cost-center   = "YOUR-COST-CENTER"
  owner         = "your-team"
  service-phase = "lab"
}
```

Node pools inherit these tags. A value in `node_pools.<name>.tags` overrides an
inherited value; an explicit `null` removes that key from that pool's desired
tags. This allows a child resource's existing tag set to be represented without
changing tags on the cluster or other resources. Terraform continues to detect
tag drift; the fix does not ignore all tags or hardcode organization-specific
values into shared modules.

## Keep authentication inputs known

The cluster module reads the existing cluster's API URL, console URL, DNS fields,
and OIDC issuer using a separate read-only AzAPI data source. The lookup ID is
built from the resource group and cluster name, independently of the managed
cluster's changing response. Actual changes in those returned endpoints still
reach their consumers; these values are not frozen or ignored.

On initial creation, a missing cluster returns no lookup output. The module then
uses the managed resource's creation response. Each endpoint is extracted
separately: the full resource response and the filtered lookup response have
different nested object shapes and cannot be used as whole-object conditional
alternatives. `ignore_not_found` requires AzAPI
2.12 or later; the existing provider lockfile already selects 2.12.0.

Whole-module `depends_on` declarations are avoided here because they can defer
unrelated data reads. Initial cluster creation still waits for operator RBAC:
the identities module's `cluster_identity_ids` output explicitly depends on the
operator role assignments. Endpoint and identity references order Entra
registration without depending on every cluster operation.

## Check the existing version separately

Keep the local profile on its deployed control-plane and worker versions while
checking drift. From the repository root, run:

```bash
make -C terraform cluster.my-cluster.plan
```

Review planned baseline changes before combining them with an upgrade. An
upstream deployment's External Secrets identity, Key Vault role, federated
credential, and Terraform CIDR validation record should remain at their
existing addresses. Check whether the BGP Cloud Connector federation and
Entra callbacks still have consumers before applying their removal.
[ARO preparation guide](../../README.md)

After the baseline is clean, change `cluster_version` in the profile and plan
again. The expected managed-resource change is the existing cluster's version
update. Its computed response can be unknown while the Entra ownership and
console redirects stay known.

## Regression checks

`terraform/modules/aro/drift.tftest.hcl` uses only mocked providers. It creates temporary test
state, checks a baseline plan, and plans a 4.20-to-4.21 control-plane upgrade with
workers held on 4.20.46. The missing-cluster lookup is covered during creation.
The cluster module tests also cover inherited tag overrides and null exclusions.
The drift fixture deliberately gives the resource a full response and the
lookup a filtered response to cover their different object types.

These tests do not replace a fresh live plan. The operator runs that plan and
reviews the result before any apply.
