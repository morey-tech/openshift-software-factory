.DEFAULT_GOAL := help
SHELL := /bin/bash
ROOT_DIR := $(abspath $(dir $(lastword $(MAKEFILE_LIST))))
ARO_MODULE := $(ROOT_DIR)/modules/aro
ARO_ROOT := $(ROOT_DIR)/roots/aro
ARO_SCRIPTS := $(ARO_MODULE)/scripts
TEST_ROOTS := $(ARO_MODULE) $(wildcard $(ARO_MODULE)/modules/*)

.PHONY: help setup fmt lint test

help:
	@printf '%s\n' \
	  'make cluster.<profile>.<operation>' \
	  '  init, plan, apply, destroy, versions, kubeconfig, console-secret, pull-secret' \
	  '  setup, external-auth, bootstrap-config, revoke-credentials, jump-key, jump, sshuttle.connect' \
	  'See clusters/README.md for profiles and modules/aro/README.md for ARO operations.' \
	  'Run make setup for ARO tooling, or make fmt, lint, and test for local checks.'

cluster.%:
	@set -e; \
	IFS=. read -r _ profile operation <<< "$@"; \
	if [[ ! "$$profile" =~ ^[a-zA-Z0-9][a-zA-Z0-9_-]*$$ || -z "$$operation" ]]; then \
	  echo 'Usage: make cluster.<profile>.<operation>' >&2; exit 1; \
	fi; \
	platform_file="$(ROOT_DIR)/clusters/$$profile/platform"; \
	if [[ ! -f "$$platform_file" ]]; then \
	  echo "Missing $$platform_file. See clusters/README.md." >&2; exit 1; \
	fi; \
	platform=$$(cat "$$platform_file"); \
	case "$$platform" in \
	  aro) ;; \
	  *) echo "Unsupported cluster platform: $$platform" >&2; exit 1 ;; \
	esac; \
	$(MAKE) -f "$(ROOT_DIR)/Makefile.cluster" CLUSTER_PROFILE="$$profile" PLATFORM="$$platform" "$$operation"

setup:
	bash "$(ARO_SCRIPTS)/setup.sh"

fmt:
	terraform fmt -recursive "$(ROOT_DIR)"
	@if command -v shfmt >/dev/null; then shfmt -w -i 2 -ci -bn "$(ARO_SCRIPTS)"; fi

lint:
	@set -e; unset TF_DATA_DIR TF_WORKSPACE; \
	for directory in "$(ARO_ROOT)" $(TEST_ROOTS); do \
	  terraform -chdir="$$directory" init -backend=false -input=false; \
	  terraform -chdir="$$directory" validate; \
	  if [[ -f "$$directory/.tflint.hcl" ]] && command -v tflint >/dev/null; then \
	    (cd "$$directory" && tflint --init && tflint); \
	  fi; \
	done
	@if command -v shellcheck >/dev/null; then \
	  cd "$(ARO_SCRIPTS)" && shellcheck --external-sources *.sh; \
	else echo 'ShellCheck unavailable'; fi

test: lint
	@set -e; unset TF_DATA_DIR TF_WORKSPACE TF_VAR_cluster TF_VAR_aro TF_VAR_operator_inputs; \
	for directory in "$(ARO_ROOT)" $(TEST_ROOTS); do \
	  terraform -chdir="$$directory" test; \
	done
	@if command -v bats >/dev/null; then bats "$(ARO_MODULE)/tests/bats"; \
	else echo 'Bats unavailable'; fi
