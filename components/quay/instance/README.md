# Quay — Instance

This folder is managed by the `operands` ApplicationSet.

## Contents

| File | Purpose |
|------|---------|
| `config.json` | Declares the target namespace (`quay-operator`) for the Argo CD Application |
| `manifests/quayregistry.yaml` | `QuayRegistry` CR — deploys the Quay container registry |

## Notes

- **Namespace:** `quay-operator` — the `QuayRegistry` CR must be deployed in the same namespace as the operator; deploying it elsewhere will cause the operator to ignore it
- **Registry name:** `registry` — the operator-generated route will be `registry-quay-quay-operator.<cluster-domain>`
- The operator manages the active components and generates the configuration bundle. Mirroring and monitoring are disabled.
- **Clair** scans stored images for vulnerabilities.
- **Object storage** is supplied by the profile. ARO creates a dedicated Azure Blob account and container. External Secrets writes the `config.yaml` bundle into the `quay-storage-config` Secret referenced by `QuayRegistry`. [Prerequisites](../../../docs/prerequisites.md#object-storage-for-quay)
- See [ADR-0012](../../../docs/decisions/0012-quay-registry-component-configuration.md) for the rationale behind the component choices.

Bootstrap checks for an existing registry before selecting external storage.
Plan image data migration separately when switching an existing registry's backend.
