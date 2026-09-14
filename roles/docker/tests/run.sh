#!/usr/bin/env bash

set -euo pipefail

TESTS_DIR="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$TESTS_DIR/../../.." && pwd)"
ANSIBLE_PLAYBOOK="${ANSIBLE_PLAYBOOK:-ansible-playbook}"

ANSIBLE_ROLES_PATH="$ROOT/roles" \
ANSIBLE_LOCAL_TEMP="${ANSIBLE_LOCAL_TEMP:-/tmp/habr-docker-tests}" \
"$ANSIBLE_PLAYBOOK" --syntax-check "$TESTS_DIR/syntax.yml"

for playbook in "$TESTS_DIR"/test_*.yml; do
  echo "=== ${playbook#"$ROOT/"} ==="
  if [[ "${playbook##*/}" == "test_fresh_host_check_mode.yml" ]]; then
    ANSIBLE_ROLES_PATH="$ROOT/roles" \
    ANSIBLE_LOCAL_TEMP="${ANSIBLE_LOCAL_TEMP:-/tmp/habr-docker-tests}" \
    "$ANSIBLE_PLAYBOOK" --check "$playbook"
  else
    ANSIBLE_ROLES_PATH="$ROOT/roles" \
    ANSIBLE_LOCAL_TEMP="${ANSIBLE_LOCAL_TEMP:-/tmp/habr-docker-tests}" \
    "$ANSIBLE_PLAYBOOK" "$playbook"
  fi
done
