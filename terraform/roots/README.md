# Terraform roots

Each platform has a shared root under this directory. A root configures the
backend and providers and calls the reusable platform module. Make selects
one profile from [clusters](../clusters/README.md) and supplies that
profile's inputs, state path, and Terraform data directory.

- [`aro/`](aro/) calls the [ARO module](../modules/aro/README.md) for Azure
  Red Hat OpenShift with hosted control planes and provisions the factory's
  Quay Blob backend for that profile.
