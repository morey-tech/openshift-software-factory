#!/usr/bin/env bash
# Configures GitLab instance settings, creates the group hierarchy, and seeds
# the software-factory-catalog repo for RHDH golden path template discovery.
#
# Groups created:
#   software-factory/           (top-level)
#   software-factory/platform   (platform repos, including the catalog)
#   software-factory/apps       (repos scaffolded by the golden path template)
#
# Repos created:
#   software-factory/platform/software-factory-catalog
#     ├── catalog-info.yaml     (Backstage Location pointing to ./template.yaml)
#     └── template.yaml         (Quarkus golden path Template entity)
set -euo pipefail

echo "Discovering apps domain from cluster ingress config..."
APPS_DOMAIN=$(oc get ingresses.config.openshift.io cluster -o jsonpath='{.spec.domain}')
GITLAB_URL="https://gitlab.${APPS_DOMAIN}"
echo "GitLab URL: ${GITLAB_URL}"

PLATFORM_TOKEN=$(oc get secret gitlab-platform-token -n gitlab-system \
  -o jsonpath='{.data.token}' | base64 -d)
if [[ -z "$PLATFORM_TOKEN" ]]; then
  echo "ERROR: GitLab platform token is empty" >&2
  exit 1
fi

echo "Waiting for GitLab to become healthy..."
# GitLab can take 30-60 minutes on initial deployment (Postgres migration,
# asset compilation, etc.). 360 attempts × 10s = 60 minutes maximum wait.
MAX_ATTEMPTS=360
ATTEMPT=0
until curl -skf --max-time 10 "${GITLAB_URL}/-/health" &>/dev/null; do
  ATTEMPT=$((ATTEMPT + 1))
  HTTP_STATUS=$(curl -sk --max-time 10 -o /dev/null -w "%{http_code}" "${GITLAB_URL}/-/health" 2>&1 || true)
  CURL_EXIT=$?
  echo "  GitLab not ready yet (attempt ${ATTEMPT}/${MAX_ATTEMPTS}): HTTP=${HTTP_STATUS} curl_exit=${CURL_EXIT}"
  if [[ ${ATTEMPT} -ge ${MAX_ATTEMPTS} ]]; then
    echo "ERROR: GitLab did not become healthy after $((MAX_ATTEMPTS * 10))s"
    exit 1
  fi
  sleep 10
done
echo "GitLab is healthy."

echo "Disabling public signup and Web IDE single-origin fallback..."
SETTINGS_URL="${GITLAB_URL}/api/v4/application/settings"
curl -fsS --max-time 15 --request PUT \
  --header @- --header 'Content-Type: application/json' \
  --data '{"signup_enabled":false,"vscode_extension_marketplace_single_origin_fallback_enabled":false}' \
  "$SETTINGS_URL" <<< "PRIVATE-TOKEN: ${PLATFORM_TOKEN}" >/dev/null

if ! curl -fsS --max-time 15 --header @- "$SETTINGS_URL" <<< "PRIVATE-TOKEN: ${PLATFORM_TOKEN}" \
  | jq -e '.signup_enabled == false and .vscode_extension_marketplace_single_origin_fallback_enabled == false' >/dev/null; then
  echo "ERROR: GitLab did not confirm that public signup and Web IDE single-origin fallback are disabled." >&2
  exit 1
fi
echo "GitLab instance settings verified."

ensure_resource() {
  local collection=$1 path=$2 body=$3 response status
  local endpoint="${GITLAB_URL}/api/v4/${collection}"

  response=$(curl -sk --max-time 15 -w $'\n%{http_code}' \
    -H "PRIVATE-TOKEN: ${PLATFORM_TOKEN}" "${endpoint}/${path//\//%2F}") || return
  status=${response##*$'\n'}
  case "$status" in
    200)
      echo "Found ${path}." >&2
      printf '%s\n' "${response%$'\n'*}"
      ;;
    404)
      echo "Creating ${path}..." >&2
      curl -skf --max-time 15 -H "PRIVATE-TOKEN: ${PLATFORM_TOKEN}" \
        -H "Content-Type: application/json" --data "$body" "$endpoint"
      ;;
    *)
      echo "ERROR: Lookup for ${path} returned HTTP ${status}." >&2
      return 1
      ;;
  esac
}

SF_ID=$(ensure_resource groups software-factory \
  '{"name":"Software Factory","path":"software-factory","visibility":"private"}' | jq -er '.id | numbers')
PLATFORM_ID=$(ensure_resource groups software-factory/platform \
  "{\"name\":\"Platform\",\"path\":\"platform\",\"parent_id\":${SF_ID},\"visibility\":\"private\"}" | jq -er '.id | numbers')
ensure_resource groups software-factory/apps \
  "{\"name\":\"Apps\",\"path\":\"apps\",\"parent_id\":${SF_ID},\"visibility\":\"private\"}" | jq -e '.id | numbers' >/dev/null

CATALOG_PATH=software-factory/platform/software-factory-catalog
CATALOG_RESPONSE=$(ensure_resource projects "$CATALOG_PATH" \
  "{\"name\":\"software-factory-catalog\",\"path\":\"software-factory-catalog\",\"namespace_id\":${PLATFORM_ID},\"visibility\":\"private\"}")
CATALOG_EMPTY=$(jq -er '.empty_repo | booleans | tostring' <<< "$CATALOG_RESPONSE")
if [[ "$CATALOG_EMPTY" == false ]]; then
  echo "Catalog repository already has commits."
  exit 0
fi

# --- Seed catalog repository via git ---
# Clones the platform repo (single source of truth for template files) and
# pushes catalog/templates/quarkus-web-template/ as the catalog repo root.
# This avoids duplicating any file content in this script.
echo "Seeding catalog repository via git..."
TEMP_DIR=$(mktemp -d)
trap 'rm -rf -- "$TEMP_DIR"' EXIT

echo "Cloning platform repo to get authoritative template files..."
git clone --depth=1 https://github.com/morey-tech/openshift-software-factory.git "$TEMP_DIR/source"

git init -b main "$TEMP_DIR/catalog"
cd "$TEMP_DIR/catalog"
git config user.email "platform-init@software-factory.local"
git config user.name "Platform Init Job"
git remote add origin "${GITLAB_URL}/${CATALOG_PATH}.git"

# Copy the full template directory (catalog-info.yaml, template.yaml,
# skeleton/, gitops-skeleton/) as the catalog repo root.
cp -r "$TEMP_DIR/source/catalog/templates/quarkus-web-template/." .

git add -A
git commit -m "Initial platform catalog seed"
GIT_CONFIG_COUNT=1 \
  GIT_CONFIG_KEY_0=http.extraHeader \
  GIT_CONFIG_VALUE_0="Authorization: Basic $(printf 'oauth2:%s' "$PLATFORM_TOKEN" | base64 -w0)" \
  GIT_TERMINAL_PROMPT=0 git push origin main

echo "Seeded ${CATALOG_PATH}."
