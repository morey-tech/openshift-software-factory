# GitOps bootstrap

The bootstrap playbook installs External Secrets Operator on a prepared cluster
and waits for the OIDC credential to sync. It then installs OpenShift GitOps
and configures the factory's Argo CD issuer and administrator groups. It seeds the standalone
Application that reconciles the instance and the root Application that loads
the operator and operand ApplicationSets. [Ansible bootstrap guide](../../README.md)
