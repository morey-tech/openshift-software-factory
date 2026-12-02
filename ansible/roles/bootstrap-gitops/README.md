# GitOps bootstrap

The bootstrap playbook installs OpenShift GitOps on a prepared cluster and starts the factory's Argo CD instance. It seeds the standalone Application that reconciles the instance and the root Application that loads the operator and operand ApplicationSets. [Ansible bootstrap playbook](../../bootstrap.yaml)
