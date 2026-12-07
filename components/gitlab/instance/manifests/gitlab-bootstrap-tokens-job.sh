#!/usr/bin/env bash
# Issues the initial automation tokens through the GitLab Toolbox Rails runner.
set -euo pipefail

NAMESPACE=gitlab-system
JOB_NAME=job-gitlab-bootstrap-tokens
: "${JOB_UID:?Job controller UID is required}"

create_token_secret() {
  local secret_name=$1
  local lifetime_days=$2
  local scopes=$3
  local existing output token

  existing=$(oc -n "$NAMESPACE" get secret "$secret_name" --ignore-not-found -o name)
  if [[ -n "$existing" ]]; then
    echo "Secret $secret_name already exists."
    return
  fi

  echo "Waiting to issue $secret_name in GitLab Toolbox..."
  for (( attempt = 1; attempt <= 360; attempt++ )); do
    if output=$(oc -n "$NAMESPACE" exec -i --pod-running-timeout=5s deployment/gitlab-toolbox -c toolbox -- \
      /srv/gitlab/bin/rails runner - 2>/dev/null <<RUBY
root = User.find_by!(username: "root")
root.personal_access_tokens.transaction do
  root.personal_access_tokens.where(name: "$secret_name", revoked: false).find_each(&:revoke!)
  token = root.personal_access_tokens.create!(
    name: "$secret_name",
    scopes: "$scopes".split(","),
    expires_at: Date.current + $lifetime_days
  )
  puts "FACTORY_TOKEN=#{token.token}"
end
RUBY
    ); then
      token=$(sed -n 's/^FACTORY_TOKEN=//p' <<< "$output")
      # GitLab routable tokens contain dot-separated fields.
      if [[ "$token" =~ ^[a-zA-Z0-9_.-]+$ ]]; then
        cat <<EOF | oc -n "$NAMESPACE" create -f -
apiVersion: v1
kind: Secret
metadata:
  name: $secret_name
  ownerReferences:
    - apiVersion: batch/v1
      kind: Job
      name: $JOB_NAME
      uid: $JOB_UID
      controller: true
type: Opaque
stringData:
  token: "$token"
EOF
        return
      fi
    fi
    if (( attempt % 6 == 0 )); then
      echo "GitLab has not issued $secret_name after $attempt attempts."
    fi
    sleep 10
  done

  echo "ERROR: GitLab Toolbox did not issue $secret_name" >&2
  return 1
}

create_token_secret gitlab-platform-token 7 api,write_repository
create_token_secret gitlab-rhdh-token 365 read_api,read_repository,write_repository
