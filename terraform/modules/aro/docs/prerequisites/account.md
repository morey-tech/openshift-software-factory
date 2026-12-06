# ARO account prerequisites

- Select an Azure subscription and region where ARO HCP is available. Confirm
  that the region offers the worker sizes and OpenShift versions specified
  in your profile and that your subscription has compute quota for them.
- Use an Azure identity with permission to create the cluster, network,
  managed identities, Key Vault, and required role assignments. Scope
  access to the deployment's resource group where practical. Resource
  provider registration requires subscription-level access.
- For Terraform-managed Entra authentication, the deployer needs permission
  to manage the application and security group in the tenant and to read the
  bootstrap user's directory entry. Ansible uses the temporary administrator
  kubeconfig to set OpenShift RBAC and starts ESO to sync the console
  credential from Key Vault.

## Operator tooling

Use Terraform 1.9 or later, Azure CLI 2.93 or later with the unified `aro`
extension, `jq`, and `oc`. Dev Spaces installs Terraform, Azure CLI, and the
extension at workspace startup. [Dev Spaces tooling](../../../../../README.md#openshift-dev-spaces)

Private APIs also require connectivity from the operator workstation. To
check the local tooling, run the setup target. [ARO preparation guide](../../README.md)

If admin credential requests fail because the standalone `aro-hcp`
extension shadows the unified commands, remove the legacy extension and
upgrade the unified `aro` extension:

```bash
az extension remove --name aro-hcp
az extension add --name aro --upgrade
```
