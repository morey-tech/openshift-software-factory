# Bootstrap

This directory contains the two ApplicationSets that drive the App-of-Apps pattern. It is targeted by the root Argo CD Application, which is applied externally via the [Ansible bootstrap playbook](../ansible/bootstrap.yaml).

## Contents

| File | Purpose |
|------|---------|
| `operators-appset.yaml` | ApplicationSet using git files generator to discover `components/*/operator/config.json` |
| `operands-appset.yaml` | ApplicationSet using git files generator to discover `components/*/instance/config.json` |

Each ApplicationSet reads the destination namespace from `config.json` and
derives the Application name and `manifests/` source path from the file's
directory. Operand entries can set `syncRetryLimit` to retry sync failures
while an operator or another dependency becomes ready. Ansible seeds the
standalone Argo CD instance Application directly.
[ADR 0011](../docs/decisions/0011-decouple-gitops-instance-from-bootstrap-cascade.md)
