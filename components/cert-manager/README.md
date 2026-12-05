# cert-manager

Red Hat OpenShift cert-manager — TLS certificate lifecycle management.

- `operator/` — Subscription, OperatorGroup, and the `openshift-routes` Helm chart for Route TLS support
- `instance/` — ApplicationSet configuration for optional issuer manifests

## Fresh clusters

Both components are disabled in their `config.json` files. The GitLab Operator
needs cert-manager for its webhook certificate. Provide a working cert-manager
installation or enable the operator component before installing GitLab. The
GitLab public endpoint uses the cluster's wildcard ingress certificate.
[GitLab Operator prerequisites](https://docs.gitlab.com/operator/installation/#tls-certificates)

To discover what is available on your cluster:

```bash
oc get clusterissuer
oc get certmanager
oc get certificates -A
```

Enable the instance component when supplying issuer manifests in
`instance/manifests/` for workloads that require them.
