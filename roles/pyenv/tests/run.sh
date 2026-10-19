#!/usr/bin/env bash
set -euo pipefail
TESTS_DIR="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$TESTS_DIR/../../.." && pwd)"
run_playbook() {
  ANSIBLE_ROLES_PATH="$ROOT/roles" \
  ANSIBLE_LOCAL_TEMP="${ANSIBLE_LOCAL_TEMP:-/tmp/habr-pyenv-tests}" \
  ANSIBLE_REMOTE_TEMP="${ANSIBLE_REMOTE_TEMP:-/tmp/habr-pyenv-remote}" \
  "${ANSIBLE_PLAYBOOK:-ansible-playbook}" "$@"
}
for playbook in "$TESTS_DIR"/test_*.yml; do
  if [[ "$playbook" == "$TESTS_DIR/test_definitions_check.yml" ]]; then
    run_playbook "$playbook" --check
  else
    run_playbook "$playbook"
  fi
done
