#!/usr/bin/env bash
# Populates the rhdh-secrets Secret with all credentials RHDH needs at startup:
#   GITLAB_TOKEN   — GitLab root PAT (read_api, read/write_repository)
#   BACKEND_SECRET — random secret for the RHDH backend
#   APPS_DOMAIN    — cluster wildcard domain (e.g. apps.cluster.example.com)
#   ARGOCD_TOKEN   — API token for the ArgoCD local user 'rhdh'
#
# The ArgoCD token is read from the Secret that the ArgoCD operator auto-generates
# when localUsers[].autoRenewToken is true (Secret: argocd-rhdh-token in openshift-gitops).
#
# Follows the Job-generated secret pattern from ADR-0018.
set -euo pipefail

SECRET_NAME="rhdh-secrets"
SECRET_NAMESPACE="rhdh"
JOB_NAME="job-rhdh-secrets-init"
JOB_NAMESPACE="rhdh"
GITLAB_SECRET_NAME="gitlab-rhdh-token"
GITLAB_SECRET_NAMESPACE="gitlab-system"
ARGOCD_TOKEN_SECRET_NAME="rhdh-local-user"
ARGOCD_TOKEN_SECRET_NAMESPACE="openshift-gitops"

echo "Checking if ${SECRET_NAME} already exists..."
if oc get secret "${SECRET_NAME}" -n "${SECRET_NAMESPACE}" &>/dev/null; then
  # Check which required fields are present.
  # GITLAB_TOKEN and BACKEND_SECRET are generated (rotating them would break existing sessions)
  # so they are never overwritten. APPS_DOMAIN and ARGOCD_TOKEN are stable and safe to patch
  # in if missing.
  _field_value() {
    oc get secret "${SECRET_NAME}" -n "${SECRET_NAMESPACE}" \
      -o jsonpath="{.data.$1}" 2>/dev/null | base64 -d 2>/dev/null || true
  }

  HAS_TOKEN=$(_field_value GITLAB_TOKEN)
  HAS_SECRET=$(_field_value BACKEND_SECRET)
  HAS_DOMAIN=$(_field_value APPS_DOMAIN)
  HAS_ARGOCD=$(_field_value ARGOCD_TOKEN)

  if [[ -n "${HAS_TOKEN}" && -n "${HAS_SECRET}" && -n "${HAS_DOMAIN}" && -n "${HAS_ARGOCD}" ]]; then
    echo "Secret ${SECRET_NAME} already has all required fields, nothing to do."
    exit 0
  fi

  if [[ -n "${HAS_TOKEN}" && -n "${HAS_SECRET}" ]]; then
    # Generated fields are present; patch in any missing stable fields without
    # touching GITLAB_TOKEN or BACKEND_SECRET.
    PATCH_DATA="{}"
    if [[ -z "${HAS_DOMAIN}" ]]; then
      echo "Patching missing APPS_DOMAIN..."
      APPS_DOMAIN=$(oc get ingresses.config.openshift.io cluster -o jsonpath='{.spec.domain}')
      PATCH_DATA=$(echo "${PATCH_DATA}" | \
        python3 -c "import sys,json; d=json.load(sys.stdin); d.setdefault('stringData',{})['APPS_DOMAIN']='${APPS_DOMAIN}'; print(json.dumps(d))")
    fi
    if [[ -z "${HAS_ARGOCD}" ]]; then
      echo "Patching missing ARGOCD_TOKEN..."
      ARGOCD_TOKEN=$(oc get secret "${ARGOCD_TOKEN_SECRET_NAME}" \
        -n "${ARGOCD_TOKEN_SECRET_NAMESPACE}" \
        -o jsonpath='{.data.token}' | base64 -d)
      if [[ -z "${ARGOCD_TOKEN}" ]]; then
        echo "ERROR: ArgoCD token Secret '${ARGOCD_TOKEN_SECRET_NAME}' not found or empty"
        exit 1
      fi
      PATCH_DATA=$(echo "${PATCH_DATA}" | \
        python3 -c "import sys,json; d=json.load(sys.stdin); d.setdefault('stringData',{})['ARGOCD_TOKEN']='${ARGOCD_TOKEN}'; print(json.dumps(d))")
    fi
    oc patch secret "${SECRET_NAME}" -n "${SECRET_NAMESPACE}" \
      --type=merge \
      --patch "${PATCH_DATA}"
    echo "Patched ${SECRET_NAME} with missing fields."
    exit 0
  fi

  # Generated fields are missing — delete so the full creation flow runs.
  echo "Secret ${SECRET_NAME} is missing generated fields, deleting for recreation..."
  oc delete secret "${SECRET_NAME}" -n "${SECRET_NAMESPACE}"
fi

echo "Discovering apps domain from cluster ingress config..."
APPS_DOMAIN=$(oc get ingresses.config.openshift.io cluster \
  -o jsonpath='{.spec.domain}')
echo "Waiting for the GitLab token Secret..."
GITLAB_TOKEN=""
for (( attempt = 1; attempt <= 420; attempt++ )); do
  GITLAB_TOKEN=$(oc get secret "$GITLAB_SECRET_NAME" -n "$GITLAB_SECRET_NAMESPACE" \
    --ignore-not-found -o jsonpath='{.data.token}' | base64 -d)
  if [[ -n "$GITLAB_TOKEN" ]]; then
    break
  fi
  sleep 10
done
if [[ -z "$GITLAB_TOKEN" ]]; then
  echo "ERROR: GitLab token Secret '$GITLAB_SECRET_NAME' is missing or empty" >&2
  exit 1
fi

echo "Reading ArgoCD local-user token for 'rhdh'..."
ARGOCD_TOKEN=$(oc get secret "${ARGOCD_TOKEN_SECRET_NAME}" \
  -n "${ARGOCD_TOKEN_SECRET_NAMESPACE}" \
  -o jsonpath='{.data.apiToken}' | base64 -d)
if [[ -z "${ARGOCD_TOKEN}" ]]; then
  echo "ERROR: ArgoCD token Secret '${ARGOCD_TOKEN_SECRET_NAME}' not found or empty in ${ARGOCD_TOKEN_SECRET_NAMESPACE}"
  exit 1
fi
echo "ArgoCD token retrieved successfully."

echo "Generating BACKEND_SECRET..."
BACKEND_SECRET=$(head -c 32 /dev/urandom | base64)

echo "Fetching Job UID for ownerReference..."
JOB_UID=$(oc get job "${JOB_NAME}" -n "${JOB_NAMESPACE}" -o jsonpath='{.metadata.uid}')

echo "Creating Secret ${SECRET_NAME} in ${SECRET_NAMESPACE}..."
cat <<EOF | oc apply -f -
apiVersion: v1
kind: Secret
metadata:
  name: ${SECRET_NAME}
  namespace: ${SECRET_NAMESPACE}
  ownerReferences:
    - apiVersion: batch/v1
      blockOwnerDeletion: false
      controller: true
      kind: Job
      name: ${JOB_NAME}
      uid: ${JOB_UID}
type: Opaque
stringData:
  GITLAB_TOKEN: "${GITLAB_TOKEN}"
  BACKEND_SECRET: "${BACKEND_SECRET}"
  APPS_DOMAIN: "${APPS_DOMAIN}"
  ARGOCD_TOKEN: "${ARGOCD_TOKEN}"
EOF

echo "Done. The rhdh-secrets Secret has been created in the ${SECRET_NAMESPACE} namespace."
