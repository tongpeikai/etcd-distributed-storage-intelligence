#!/usr/bin/env bash
set -euo pipefail
root="${ETCD_DIST:-/home/kyle/etcd-fresh/dist}"
work="${1:-/home/kyle/etcd-restore-e2e}"
rm -rf "$work"; mkdir -p "$work"
"$root/etcd-linux" --name source --data-dir "$work/source" \
  --listen-client-urls http://127.0.0.1:3379 --advertise-client-urls http://127.0.0.1:3379 \
  --listen-peer-urls http://127.0.0.1:3380 --initial-advertise-peer-urls http://127.0.0.1:3380 \
  --initial-cluster source=http://127.0.0.1:3380 --initial-cluster-state new >"$work/source.log" 2>&1 &
pid=$!; trap 'kill "$pid" 2>/dev/null || true' EXIT
export ETCDCTL_API=3
for i in {1..30}; do "$root/etcdctl-linux" --endpoints=127.0.0.1:3379 endpoint health >/dev/null 2>&1 && break; sleep 1; done
"$root/etcdctl-linux" --endpoints=127.0.0.1:3379 put restore-key restore-value
"$root/etcdctl-linux" --endpoints=127.0.0.1:3379 snapshot save "$work/source.db"
kill "$pid"; wait "$pid" 2>/dev/null || true; trap - EXIT
"$root/etcdutl-linux" snapshot restore "$work/source.db" --data-dir "$work/restored"
"$root/etcd-linux" --name restored --data-dir "$work/restored" \
  --listen-client-urls http://127.0.0.1:4379 --advertise-client-urls http://127.0.0.1:4379 \
  --listen-peer-urls http://127.0.0.1:4380 --initial-advertise-peer-urls http://127.0.0.1:4380 \
  --initial-cluster restored=http://127.0.0.1:4380 --initial-cluster-state new >"$work/restored.log" 2>&1 &
rpid=$!; trap 'kill "$rpid" 2>/dev/null || true' EXIT
for i in {1..30}; do "$root/etcdctl-linux" --endpoints=127.0.0.1:4379 endpoint health >/dev/null 2>&1 && break; sleep 1; done
actual=$("$root/etcdctl-linux" --endpoints=127.0.0.1:4379 get restore-key --print-value-only)
test "$actual" = restore-value
printf '{"source":"%s","restored_endpoint":"127.0.0.1:4379","key":"restore-key","value":"%s","verified":true}\n' "$work/source.db" "$actual" | tee "$work/result.json"
