#!/usr/bin/env bash
set -euo pipefail

root="${ETCD_DIST:-/home/kyle/etcd-fresh/dist}"
work="${1:-/home/kyle/etcd-admission-load}"
base="${2:-25900}"
rm -rf "$work"; mkdir -p "$work"
pids=()
cleanup() { for pid in "${pids[@]:-}"; do kill "$pid" 2>/dev/null || true; done; wait 2>/dev/null || true; }
trap cleanup EXIT

for i in 0 1 2; do
  c=$((base + i*10)); p=$((c+1)); n=$((i+1))
  "$root/etcd-linux" --name "n$n" --data-dir "$work/n$n" \
    --listen-client-urls "http://127.0.0.1:$c" --advertise-client-urls "http://127.0.0.1:$c" \
    --listen-peer-urls "http://127.0.0.1:$p" --initial-advertise-peer-urls "http://127.0.0.1:$p" \
    --initial-cluster "n1=http://127.0.0.1:$((base+1)),n2=http://127.0.0.1:$((base+11)),n3=http://127.0.0.1:$((base+21))" \
    --initial-cluster-state new --initial-cluster-token admission-load >"$work/n$n.log" 2>&1 &
  pids+=("$!")
done

export ETCDCTL_API=3
eps="127.0.0.1:$base,127.0.0.1:$((base+10)),127.0.0.1:$((base+20))"
for _ in $(seq 1 30); do "$root/etcdctl-linux" --endpoints="$eps" endpoint health >/dev/null 2>&1 && break; sleep 1; done

start=$(date +%s%3N)
seq 1 20 | xargs -P 4 -I{} "$root/etcdctl-linux" --endpoints="$eps" put "admission-key-{}" "value-{}" >/dev/null
write_end=$(date +%s%3N)
seq 1 20 | xargs -P 4 -I{} "$root/etcdctl-linux" --endpoints="$eps" get "admission-key-{}" --print-value-only >/dev/null
read_end=$(date +%s%3N)
printf '{"scenario":"admission-concurrent-load","writes":20,"reads":20,"write_ms":%s,"read_ms":%s,"total_ms":%s,"successful":true}\n' \
  "$((write_end-start))" "$((read_end-write_end))" "$((read_end-start))" | tee "$work/result.json"
