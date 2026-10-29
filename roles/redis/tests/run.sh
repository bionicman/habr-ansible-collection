#!/usr/bin/env bash

set -euo pipefail

TESTS_DIR="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$TESTS_DIR/../../.." && pwd)"
ANSIBLE_PLAYBOOK="${ANSIBLE_PLAYBOOK:-ansible-playbook}"

for playbook in "$TESTS_DIR"/test_*.yml; do
  echo "=== ${playbook#"$ROOT/"} ==="
  ANSIBLE_ROLES_PATH="$ROOT/roles" \
  ANSIBLE_LOCAL_TEMP="${ANSIBLE_LOCAL_TEMP:-/tmp/habr-redis-tests}" \
  ANSIBLE_REMOTE_TEMP="${ANSIBLE_REMOTE_TEMP:-/tmp/habr-redis-tests/remote}" \
  "$ANSIBLE_PLAYBOOK" -i localhost, "$playbook"
done

echo "=== roles/redis/tests/test_sentinel_validator.sh ==="
bash "$TESTS_DIR/test_sentinel_validator.sh"
