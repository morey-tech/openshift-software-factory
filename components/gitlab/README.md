# GitLab

Self-hosted GitLab Community Edition — source control and collaboration platform for the software factory.

GitLab serves as the SCM for Developer Hub templates, catalog sources, and Dev Spaces git remotes. See [ADR-0014](../../docs/decisions/0014-gitlab-as-self-hosted-scm.md) for the decision rationale.

- `operator/` — Subscription and OperatorGroup for the GitLab Operator
- `instance/` — GitLab CR, external service credentials, and bootstrap jobs

## Prerequisites

- Install cert-manager before the GitLab Operator so its admission webhook can get a serving certificate. GitLab's public endpoint uses the OpenShift router's wildcard certificate. [GitLab Operator prerequisites](https://docs.gitlab.com/operator/installation/#tls-certificates) · [cert-manager component](../cert-manager/)
- Supply PostgreSQL and object storage settings through the factory secret store. The ARO Terraform profile provisions PostgreSQL and Blob storage. Argo CD deploys Valkey on OpenShift, and External Secrets Operator generates its password there. [GitLab instance setup](instance/README.md)

## Post-Deployment Setup

GitOps initializes the `software-factory` groups, seeds the catalog repository,
and provisions the Developer Hub token. Log in as `root` with the password from
the `gitlab-initial-root-password` Secret to inspect the instance.
