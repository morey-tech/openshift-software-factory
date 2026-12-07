#!/usr/bin/env bash
# Sets the cluster-specific, non-secret GitLab chart values.
set -euo pipefail

APPS_DOMAIN=$(oc get ingresses.config.openshift.io cluster -o jsonpath='{.spec.domain}')
POSTGRES_HOST=$(cat /services/postgresHost)
POSTGRES_USER=$(cat /services/postgresUser)
POSTGRES_DATABASE=$(cat /services/postgresDatabase)

if ! [[ ${APPS_DOMAIN} =~ ^[a-zA-Z0-9.-]+$ &&
        ${POSTGRES_HOST} =~ ^[a-zA-Z0-9.-]+$ &&
        ${POSTGRES_USER} =~ ^[a-zA-Z0-9_]+$ &&
        ${POSTGRES_DATABASE} =~ ^[a-zA-Z0-9_]+$ ]]; then
  echo "ERROR: invalid apps domain or PostgreSQL connection settings" >&2
  exit 1
fi

OIDC_VALUES=
if [[ -s /oidc/bootstrapAdmin ]]; then
  OIDC_VALUES=', "appConfig": {"omniauth": {
    "enabled": true,
    "providers": [{"secret": "gitlab-oidc", "key": "provider"}]
  }}'
fi

PATCH=$(cat <<EOF
{
  "spec": {
    "chart": {
      "values": {
        "global": {
          "hosts": {"domain": "${APPS_DOMAIN}"},
          "psql": {
            "host": "${POSTGRES_HOST}",
            "username": "${POSTGRES_USER}",
            "database": "${POSTGRES_DATABASE}"
          }${OIDC_VALUES}
        }
      }
    }
  }
}
EOF
)

for (( attempt = 1; attempt <= 24; attempt++ )); do
  if [[ -n "$(oc get gitlab gitlab -n gitlab-system --ignore-not-found -o name)" ]]; then
    oc patch gitlab gitlab -n gitlab-system --type=merge --field-manager=gitlab-domain-init --patch "${PATCH}"
    exit 0
  fi
  sleep 5
done
echo "ERROR: GitLab CR was not created" >&2
exit 1
