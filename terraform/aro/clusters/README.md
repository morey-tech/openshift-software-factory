# Cluster profiles

The [public example](public/terraform.tfvars) enables public API and ingress
with no jump box. Copy it to a local profile and choose the cluster name,
region, versions, network settings, and worker capacity before planning.
Follow the [ARO preparation guide](../README.md) to provision the cluster
and hand it off to Ansible.

Each local profile has its own Terraform state and provider data. The
profile values, state, jump box keys, and generated kubeconfigs are ignored
by Git.

For a private API, establish network and DNS access from the workstation
that runs cluster preparation and Ansible. The optional jump box and
`sshuttle.connect` targets are available for that purpose.
