#!/usr/bin/env bash
set -euo pipefail
root="${ETCD_DIST:-$HOME/etcd-fresh/dist}"
endpoint="${1:-127.0.0.1:2379}"
key="${2:-smoke-key}"
expected="${3:-smoke-value}"
out="${4:-$HOME/etcd-restore-validation}"
rm -rf "$out"; mkdir -p "$out"
export ETCDCTL_API=3
"$root/etcdctl-linux" --endpoints="$endpoint" snapshot save "$out/source.db"
"$root/etcdutl-linux" snapshot restore "$out/source.db" --data-dir "$out/member"
"$root/etcd-linux" --name restore --data-dir "$out/member" \
  --listen-client-urls http://127.0.0.1:32379 --advertise-client-urls http://127.0.0.1:32379 \
  --listen-peer-urls http://127.0.0.1:32380 --initial-advertise-peer-urls http://127.0.0.1:32380 \
  --initial-cluster restore=http://127.0.0.1:32380 --initial-cluster-state new >"$out/restore.log" 2>&1 &
pid=$!; trap 'kill "$pid" 2>/dev/null || true' EXIT
for i in {1..30}; do "$root/etcdctl-linux" --endpoints=127.0.0.1:32379 endpoint health >/dev/null 2>&1 && break; sleep 1; done
actual=$("$root/etcdctl-linux" --endpoints=127.0.0.1:32379 get "$key" --print-value-only)
test "$actual" = "$expected"
printf '{"source_endpoint":"%s","key":"%s","expected":"%s","actual":"%s","verified":true}\n' "$endpoint" "$key" "$expected" "$actual" | tee "$out/result.json"
