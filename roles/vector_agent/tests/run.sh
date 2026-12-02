#!/usr/bin/env bash
set -euo pipefail
ansible-playbook -i localhost, "$(dirname "$0")/test_render.yml"
