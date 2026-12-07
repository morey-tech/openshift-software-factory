# Quay — Instance

This folder is managed by the `operands` ApplicationSet.

## Contents

| File | Purpose |
|------|---------|
| `config.json` | Declares the target namespace (`quay-operator`) for the Argo CD Application |
| `manifests/quayregistry.yaml` | `QuayRegistry` CR — deploys the Quay container registry |
| `manifests/storage-external-secret.yaml` | Syncs the registry's storage configuration from the shared secret store |

## Notes

- **Namespace:** `quay-operator` — the `QuayRegistry` CR must be deployed in the same namespace as the operator; deploying it elsewhere will cause the operator to ignore it
- **Registry name:** `registry` — the operator-generated route will be `registry-quay-quay-operator.<cluster-domain>`
- The operator manages the active components. Mirroring and monitoring are disabled.
- **Clair** scans stored images for vulnerabilities.
- Quay and Clair each run two replicas. Fixed counts limit startup load during a fresh factory rollout. [ADR-0054](../../../docs/decisions/0054-run-quay-and-clair-with-fixed-replicas.md)
- **Object storage** is supplied by the profile. ARO creates a dedicated Azure Blob account and container. External Secrets writes the `config.yaml` bundle into the `quay-storage-config` Secret referenced by `QuayRegistry`. [Prerequisites](../../../docs/prerequisites.md#object-storage-for-quay)
- See [ADR-0012](../../../docs/decisions/0012-quay-registry-component-configuration.md) for the rationale behind the component choices.

Argo CD syncs the storage ExternalSecret in an earlier wave. It waits for ESO
to deliver the `config.yaml` key before creating the registry. The Application
retries sync failures while OLM installs the Quay CRD.
