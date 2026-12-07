# cert-manager

Red Hat OpenShift cert-manager — TLS certificate lifecycle management.

- `operator/` — Subscription and OperatorGroup for the default GitOps installation
- `instance/` — ApplicationSet configuration for optional issuer manifests

## Fresh clusters

The operators ApplicationSet installs Red Hat's cert-manager Operator.
GitLab Operator reconciliation requires the cert-manager `Issuer` API.
GitLab's public endpoint uses the OpenShift router's wildcard ingress
certificate for the cluster's apps domain.
[GitLab Operator prerequisites](https://docs.gitlab.com/operator/installation/#tls-certificates) · [Factory certificate decision](../../docs/decisions/0052-install-cert-manager-through-gitops.md)

To discover what is available on your cluster:

```bash
oc get certmanager cluster
oc get deployment -n cert-manager
oc get crd issuers.cert-manager.io
```

The instance component is optional. Enable it when supplying issuer
manifests in `instance/manifests/` for workloads that require their own
certificates.
