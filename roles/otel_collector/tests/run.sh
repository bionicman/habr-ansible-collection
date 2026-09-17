#!/usr/bin/env bash

set -euo pipefail

TESTS_DIR="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$TESTS_DIR/../../.." && pwd)"
ANSIBLE_PLAYBOOK="${ANSIBLE_PLAYBOOK:-ansible-playbook}"

for playbook in "$TESTS_DIR"/test_*.yml; do
  echo "=== ${playbook#"$ROOT/"} ==="
  playbook_args=("$playbook")
  if [[ "$(basename "$playbook")" == "test_check_mode.yml" ]]; then
    playbook_args=(--check "$playbook")
  fi
  ANSIBLE_ROLES_PATH="$ROOT/roles" \
  ANSIBLE_LOCAL_TEMP="${ANSIBLE_LOCAL_TEMP:-/tmp/habr-otel-collector-tests/ansible}" \
  ANSIBLE_REMOTE_TEMP="${ANSIBLE_REMOTE_TEMP:-/tmp/habr-otel-collector-tests/remote}" \
  "$ANSIBLE_PLAYBOOK" "${playbook_args[@]}"
done
