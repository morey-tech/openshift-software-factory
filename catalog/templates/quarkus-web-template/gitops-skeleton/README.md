# ${{ values.name }} GitOps

This repository contains the deployment manifests for `${{ values.name }}`. The `overlays/dev` Kustomize overlay targets `${{ values.name }}-dev`.

1. Build and publish the container image from the source repository, then obtain the digest reported by the registry.
2. In `overlays/dev/kustomization.yaml`, uncomment `newName` and `digest`. Set `newName` to the image repository and `digest` to the published `sha256` digest. Confirm `kustomize build overlays/dev` renders the Deployment image as `<repository>@sha256:<digest>`.
3. Merge the image update into `main`. Ensure Argo CD can read this repository and that the workload can pull the image if the registry requires credentials.
4. Have a platform maintainer register `argocd-application.yaml` through the platform's GitOps workflow. Argo CD then reconciles `overlays/dev` from `main`.
