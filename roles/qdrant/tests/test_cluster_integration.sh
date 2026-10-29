#!/usr/bin/env bash
# Optional disposable Qdrant 1.19.0 integration test. Requires a running Docker daemon.
set -euo pipefail

image=qdrant/qdrant:v1.19.0
key=qdrant-local-test-key
suffix="$$"
network="qdrant-role-test-$suffix"
collection="qdrant_role_test_$suffix"
names=("qdrant-role-0-$suffix" "qdrant-role-1-$suffix" "qdrant-role-2-$suffix")
volumes=("qdrant-role-0-$suffix" "qdrant-role-1-$suffix" "qdrant-role-2-$suffix")
ports=(16333 16334 16335)

cleanup() {
  docker rm -f "${names[@]}" >/dev/null 2>&1 || true
  docker network rm "$network" >/dev/null 2>&1 || true
  docker volume rm "${volumes[@]}" >/dev/null 2>&1 || true
}
trap cleanup EXIT

docker info >/dev/null
docker network create "$network" >/dev/null
for volume in "${volumes[@]}"; do docker volume create "$volume" >/dev/null; done

start_peer() {
  local n="$1"
  local -a args=(--uri "http://qdrant-role-$n:6335")
  if [[ "$n" != 0 ]]; then args+=(--bootstrap http://qdrant-role-0:6335); fi
  docker run -d --name "${names[$n]}" --network "$network" \
    --network-alias "qdrant-role-$n" \
    -p "127.0.0.1:${ports[$n]}:6333" \
    -v "${volumes[$n]}:/qdrant/storage" \
    -e QDRANT__CLUSTER__ENABLED=true \
    -e QDRANT__CLUSTER__P2P__PORT=6335 \
    -e "QDRANT__SERVICE__API_KEY=$key" \
    -e QDRANT__SERVICE__ENFORCE_INTERNAL_AUTH=true \
    "$image" ./entrypoint.sh "${args[@]}" >/dev/null
}

api() { curl -fsS -H "api-key: $key" "http://127.0.0.1:$1$2"; }
wait_peers() {
  local port="$1" expected="$2" count
  for ((count=0; count<90; count++)); do
    if api "$port" /cluster 2>/dev/null | python3 -c \
      'import json,sys; d=json.load(sys.stdin)["result"]; sys.exit(len(d["peers"]) != int(sys.argv[1]) or not d["raft_info"]["leader"])' \
      "$expected" 2>/dev/null; then return; fi
    sleep 1
  done
  echo "Timed out waiting for $expected peers on port $port" >&2
  return 1
}
peer_id() {
  api "$1" /cluster | python3 -c 'import json,sys; print(json.load(sys.stdin)["result"]["peer_id"])'
}

start_peer 0
wait_peers "${ports[0]}" 1
start_peer 1
wait_peers "${ports[0]}" 2
start_peer 2
for port in "${ports[@]}"; do wait_peers "$port" 3; done

ids=("$(peer_id "${ports[0]}")" "$(peer_id "${ports[1]}")" "$(peer_id "${ports[2]}")")
for port in "${ports[@]}"; do
  api "$port" /metrics | awk '/^# (HELP|TYPE) / { found=1 } END { exit !found }'
done

curl -fsS -X PUT -H "api-key: $key" -H 'Content-Type: application/json' \
  -d '{"vectors":{"size":2,"distance":"Cosine"},"shard_number":3,"replication_factor":2}' \
  "http://127.0.0.1:${ports[0]}/collections/$collection" >/dev/null
curl -fsS -X PUT -H "api-key: $key" -H 'Content-Type: application/json' \
  -d '{"points":[{"id":1,"vector":[0.2,0.8]}]}' \
  "http://127.0.0.1:${ports[0]}/collections/$collection/points?wait=true" >/dev/null
for port in "${ports[@]}"; do
  api "$port" "/collections/$collection/points/1" | python3 -c \
    'import json,sys; assert json.load(sys.stdin)["result"]["id"] == 1'
done

for n in 0 1 2; do
  docker restart "${names[$n]}" >/dev/null
  for port in "${ports[@]}"; do wait_peers "$port" 3; done
  test "$(peer_id "${ports[$n]}")" = "${ids[$n]}"
done

# The bootstrap target is unavailable while an initialized joining peer restarts.
docker stop "${names[0]}" >/dev/null
wait_peers "${ports[2]}" 3
docker restart "${names[1]}" >/dev/null
wait_peers "${ports[1]}" 3
test "$(peer_id "${ports[1]}")" = "${ids[1]}"
docker start "${names[0]}" >/dev/null
for port in "${ports[@]}"; do wait_peers "$port" 3; done
test "$(peer_id "${ports[0]}")" = "${ids[0]}"
echo 'Qdrant cluster bootstrap, storage, metrics, and peer identity checks passed.'
