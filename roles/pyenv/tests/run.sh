#!/usr/bin/env bash
set -euo pipefail
TESTS_DIR="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$TESTS_DIR/../../.." && pwd)"
for playbook in "$TESTS_DIR"/test_*.yml; do
  ANSIBLE_ROLES_PATH="$ROOT/roles" \
  ANSIBLE_LOCAL_TEMP="${ANSIBLE_LOCAL_TEMP:-/tmp/habr-pyenv-tests}" \
  ANSIBLE_REMOTE_TEMP="${ANSIBLE_REMOTE_TEMP:-/tmp/habr-pyenv-remote}" \
  "${ANSIBLE_PLAYBOOK:-ansible-playbook}" "$playbook"
done
