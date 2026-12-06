#!/usr/bin/env bash

# kubernetes.core treats some empty K8S_AUTH values as explicit overrides.
# Remove inherited cluster and credential overrides before loading the profile kubeconfig.
unset K8S_AUTH_CONTEXT K8S_AUTH_HOST K8S_AUTH_KUBECONFIG \
  K8S_AUTH_API_KEY K8S_AUTH_USERNAME K8S_AUTH_PASSWORD \
  K8S_AUTH_CA_CERT K8S_AUTH_SSL_CA_CERT K8S_AUTH_CLIENT_CERT K8S_AUTH_CERT_FILE \
  K8S_AUTH_CLIENT_KEY K8S_AUTH_KEY_FILE K8S_AUTH_IMPERSONATE_USER K8S_AUTH_IMPERSONATE_GROUPS

exec "${SOFTWARE_FACTORY_ANSIBLE_PYTHON:?}" "$@"
