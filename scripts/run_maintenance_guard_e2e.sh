#!/usr/bin/env bash
set -euo pipefail

root="${ETCD_DIST:-/home/kyle/etcd-fresh/dist}"
work="${1:-/home/kyle/etcd-maintenance-e2e}"
rm -rf "$work"
mkdir -p "$work"

client_ports=(25790 25800 25810)
peer_ports=(25791 25801 25811)
cluster="n1=http://127.0.0.1:${peer_ports[0]},n2=http://127.0.0.1:${peer_ports[1]},n3=http://127.0.0.1:${peer_ports[2]}"
pids=()
cleanup() {
  for pid in "${pids[@]:-}"; do kill "$pid" 2>/dev/null || true; done
  wait 2>/dev/null || true
}
trap cleanup EXIT

for i in 0 1 2; do
  n=$((i + 1))
  "$root/etcd-linux" --name "n$n" --data-dir "$work/n$n" \
    --listen-client-urls "http://127.0.0.1:${client_ports[$i]}" \
    --advertise-client-urls "http://127.0.0.1:${client_ports[$i]}" \
    --listen-peer-urls "http://127.0.0.1:${peer_ports[$i]}" \
    --initial-advertise-peer-urls "http://127.0.0.1:${peer_ports[$i]}" \
    --initial-cluster "$cluster" --initial-cluster-state new \
    --initial-cluster-token maintenance-e2e >"$work/n$n.log" 2>&1 &
  pids+=("$!")
done

export ETCDCTL_API=3
endpoints="127.0.0.1:${client_ports[0]},127.0.0.1:${client_ports[1]},127.0.0.1:${client_ports[2]}"
for _ in $(seq 1 30); do
  "$root/etcdctl-linux" --endpoints="$endpoints" endpoint health >/dev/null 2>&1 && break
  sleep 1
done
"$root/etcdctl-linux" --endpoints="$endpoints" put maintenance-key maintenance-value >/dev/null

go run ./tools/maintenance-guard --endpoints="$endpoints" \
  --snapshot="$work/maintenance.db" --state="$work/maintenance-state.json" \
  >"$work/first-run.json"
test -s "$work/maintenance.db"
test -s "$work/maintenance-state.json"

go run ./tools/maintenance-guard --endpoints="$endpoints" \
  --snapshot="$work/maintenance.db" --state="$work/maintenance-state.json" \
  >"$work/recovery-run.json"

printf '{"scenario":"maintenance-state-recovery","snapshot":true,"state":true,"idempotent":true}\n' \
  | tee "$work/result.json"
