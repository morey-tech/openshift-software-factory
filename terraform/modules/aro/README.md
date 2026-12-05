# ARO HCP module

This module provisions one Azure Red Hat OpenShift cluster with hosted control
planes. Its internal modules provision networking, cluster operators'
managed identities, Key Vault, the hosted control plane and worker pools,
Entra authentication, and an optional jump box.

`cluster` describes common OpenShift settings, including the name, region,
versions, visibility, and worker pools. `aro` adds Azure configuration. Both
interfaces are defined in [variables.tf](variables.tf). The calling root
configures providers and the state backend. The software factory's
[ARO root](../../aro/root/) passes in one cluster profile at a time.

Each cluster gets its own Key Vault and scoped identity for External Secrets.
Use the [ARO operator guide](../../aro/README.md) to obtain credentials and
prepare the cluster for Ansible.
