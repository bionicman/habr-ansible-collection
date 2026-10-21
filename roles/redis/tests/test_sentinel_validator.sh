#!/usr/bin/env bash
set -euo pipefail

TESTS_DIR="$(cd "$(dirname "$0")" && pwd)"
work_dir=$(mktemp -d)
trap 'rm -rf "$work_dir"' EXIT

cat >"$work_dir/timeout" <<'EOF'
#!/bin/sh
shift
exec "$@"
EOF
cat >"$work_dir/redis-server" <<'EOF'
#!/bin/sh
cp "$1" "$CAPTURED_CONFIG"
printf '%s\n' called >>"$MOCK_CALLS"
if grep -q 'invalid-directive' "$1"; then
    printf '%s\n' ">>> 'sentinel auth-pass test-redis sentinel-secret'" >&2
    exit 1
fi
if grep -Eq '^sentinel monitor [^ ]+ [^ ]+ bad-port [^ ]+$' "$1"; then
    printf '%s\n' 'Invalid Sentinel monitor port' >&2
    exit 1
fi
exit 124
EOF
chmod 700 "$work_dir/timeout" "$work_dir/redis-server"

cat >"$work_dir/sentinel.conf" <<'EOF'
bind 10.40.2.99
sentinel announce-ip 10.40.2.99
sentinel announce-port 26379
sentinel monitor test-redis 10.40.2.226 6379 2
sentinel auth-pass test-redis sentinel-secret
EOF

export PATH="$work_dir:$PATH"
export REDIS_SERVER_BINARY="$work_dir/redis-server"
export CAPTURED_CONFIG="$work_dir/captured.conf"
export MOCK_CALLS="$work_dir/mock-calls"
sh "$TESTS_DIR/../files/validate-sentinel-config" "$work_dir/sentinel.conf"

if grep -Eq '10\.40\.2\.(99|226)|announce-' "$CAPTURED_CONFIG"; then
    echo 'Validation reached a production endpoint or announcement' >&2
    exit 1
fi
grep -q 'sentinel monitor test-redis 127.0.0.1 1 2' "$CAPTURED_CONFIG"

cp "$work_dir/sentinel.conf" "$work_dir/sentinel-valid.conf"
printf '%s\n' 'invalid-directive' >>"$work_dir/sentinel.conf"
if sh "$TESTS_DIR/../files/validate-sentinel-config" "$work_dir/sentinel.conf" >"$work_dir/output" 2>&1; then
    echo 'Invalid Sentinel configuration was accepted' >&2
    exit 1
fi
if ! grep -q 'Redis Sentinel credential directive rejected (details redacted)' "$work_dir/output"; then
    echo 'Invalid directive did not reach the mock validator' >&2
    exit 1
fi
grep -q '^invalid-directive$' "$CAPTURED_CONFIG"
if grep -Eq '10\.40\.2\.(99|226)|announce-' "$CAPTURED_CONFIG"; then
    echo 'Invalid directive validation reached a production endpoint or announcement' >&2
    exit 1
fi
if grep -q 'sentinel-secret' "$work_dir/output"; then
    echo 'Sentinel secret appeared in validation output' >&2
    exit 1
fi

sed 's/6379 2/bad-port 2/' "$work_dir/sentinel-valid.conf" >"$work_dir/sentinel-bad-port.conf"
if grep -q 'invalid-directive' "$work_dir/sentinel-bad-port.conf"; then
    echo 'Bad-port fixture contains an unrelated invalid directive' >&2
    exit 1
fi
if "$REDIS_SERVER_BINARY" "$work_dir/sentinel-bad-port.conf" >"$work_dir/mock-output" 2>&1; then
    echo 'Mock validator accepted the invalid monitor port' >&2
    exit 1
fi
grep -q '^Invalid Sentinel monitor port$' "$work_dir/mock-output"
if grep -q 'sentinel-secret' "$work_dir/mock-output"; then
    echo 'Sentinel secret appeared in mock port validation output' >&2
    exit 1
fi
mock_calls_before=$(wc -l <"$MOCK_CALLS")
if sh "$TESTS_DIR/../files/validate-sentinel-config" "$work_dir/sentinel-bad-port.conf" >"$work_dir/output" 2>&1; then
    echo 'Invalid monitor port was accepted' >&2
    exit 1
fi
if ! grep -q '^Invalid or unsafe Sentinel validation configuration$' "$work_dir/output"; then
    echo 'Invalid monitor port failed for an unrelated reason' >&2
    exit 1
fi
if [ "$(wc -l <"$MOCK_CALLS")" -ne "$mock_calls_before" ]; then
    echo 'Invalid monitor port reached the mock despite preflight rejection' >&2
    exit 1
fi
if grep -q 'sentinel-secret' "$work_dir/output"; then
    echo 'Sentinel secret appeared in port validation output' >&2
    exit 1
fi
