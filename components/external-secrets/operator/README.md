# external-secrets — operator

Ansible seeds the installation before starting Argo CD when the Subscription
is absent. The `operators` ApplicationSet picks up the same manifests on
first sync. The operator resources survive factory teardown so the cluster
can continue using ESO.

## Contents

- `config.json` enables the operator Application and declares its namespace.
- `manifests/operator.yaml` declares the operator namespace, OperatorGroup,
  and Red Hat OperatorHub Subscription.
