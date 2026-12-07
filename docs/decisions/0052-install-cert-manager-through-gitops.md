---
status: accepted
date: 2026-12-07
---

# Install cert-manager through GitOps for GitLab

## Context and Problem Statement

On a fresh ARO cluster, the GitLab Operator stopped reconciling its
workloads because Kubernetes could not resolve the cert-manager
`cert-manager.io/v1` `Issuer` kind. The bootstrap token Job kept polling
for the Toolbox deployment. The factory shipped a disabled cert-manager
operator component, so GitOps provided no cert-manager APIs on that cluster.
[GitLab Operator prerequisites](https://docs.gitlab.com/operator/installation/#tls-certificates)

How should the factory install GitLab's certificate API dependency while
using the cluster's existing public ingress certificate?

## Decision Drivers

* Make GitLab deployable on fresh OpenShift clusters through GitOps.
* Use the ARO wildcard certificate for GitLab's hostname on the cluster apps domain.
* Keep post-bootstrap operators under Argo CD ownership.

## Considered Options

* Install the Red Hat cert-manager Operator through the operators ApplicationSet.
* Require a cluster administrator to provide cert-manager as a prerequisite.
* Install cert-manager as part of the Ansible bootstrap.

## Decision Outcome

Enable the Red Hat cert-manager Operator component by default. Argo CD
creates the `cert-manager-operator` Application, and OLM installs the
operator and its certificate APIs. The GitLab Operator can reconcile
once the `Issuer` API becomes available.
[Red Hat cert-manager Operator installation](https://docs.redhat.com/en/documentation/openshift_container_platform/4.22/html/security_and_compliance/cert-manager-operator-for-red-hat-openshift)

Use the router's default wildcard certificate for the edge-terminated
GitLab route at `gitlab.<apps-domain>`. ARO with hosted control planes
provides this certificate. The GitLab Operator reconciles namespaced
SelfSigned Issuers, and the GitLab chart leaves certificate requests for
Ingress and Gateway API disabled. OLM supplies the admission webhook's
service certificate in this installation. Keep separate issuer and Route
certificate automation optional for workloads that require their own
certificates.
[ARO hosted service definition](https://learn.microsoft.com/en-us/azure/openshift/openshift-hosted-service-definition)

### Consequences

* Fresh clusters install the internal certificate APIs as part of factory reconciliation.
* GitLab keeps the cluster-provided public hostname and TLS certificate.
* Each factory cluster runs the cert-manager operator and its controllers.

### Confirmation

After GitOps sync, verify the cert-manager operator and controllers are
ready and that `issuers.cert-manager.io` is served. Verify the GitLab
Operator creates Toolbox, the token bootstrap Job writes both token
Secrets, and the GitLab public hostname presents the router's wildcard
certificate.

## Pros and Cons of the Options

### Install cert-manager through GitOps

* The factory declares a required dependency and reconciles it after bootstrap.
* The cluster needs access to the Red Hat operator catalog.

### Expect a preinstalled cert-manager

* A prepared environment can supply its existing certificate service.
* Fresh clusters require an additional setup step before GitLab reconciles.

### Install through Ansible

* Ansible can wait for the API before starting factory sync.
* It moves a GitLab prerequisite into the initial Argo CD bootstrap workflow.
