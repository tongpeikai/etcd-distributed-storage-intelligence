#!/usr/bin/env bash
set -euo pipefail
root="$HOME/etcd-fresh/dist"
chmod +x "$root/etcd-linux" "$root/etcdctl-linux"
data="$HOME/etcd-intelligence-smoke"
rm -rf "$data"; mkdir -p "$data"
history="$data/request-history.csv"
echo 'timestamp_ms,operation,key,value,result' > "$history"
for n in 1 2 3; do
  base=$((n*10000+10000)); client=$((2379+(n-1)*10000)); peer=$((2380+(n-1)*10000))
  "$root/etcd-linux" --name "n$n" --data-dir "$data/n$n" \
    --listen-client-urls "http://127.0.0.1:$client" --advertise-client-urls "http://127.0.0.1:$client" \
    --listen-peer-urls "http://127.0.0.1:$peer" --initial-advertise-peer-urls "http://127.0.0.1:$peer" \
    --initial-cluster "n1=http://127.0.0.1:2380,n2=http://127.0.0.1:12380,n3=http://127.0.0.1:22380" \
    --initial-cluster-state new --initial-cluster-token intelligence-smoke >"$data/n$n.log" 2>&1 &
  echo $! >"$data/n$n.pid"
done
trap 'kill $(cat "$data"/*.pid) 2>/dev/null || true' EXIT
export ETCDCTL_API=3
for i in {1..30}; do "$root/etcdctl-linux" --endpoints=127.0.0.1:2379 endpoint health >/dev/null 2>&1 && break; sleep 1; done
"$root/etcdctl-linux" --endpoints=127.0.0.1:2379,127.0.0.1:12379,127.0.0.1:22379 put smoke-key smoke-value
echo "$(date +%s%3N),put,smoke-key,smoke-value,ok" >> "$history"
test "$("$root/etcdctl-linux" --endpoints=127.0.0.1:2379 get smoke-key --print-value-only)" = smoke-value
echo "$(date +%s%3N),get,smoke-key,smoke-value,ok" >> "$history"
"$root/etcdctl-linux" --endpoints=127.0.0.1:2379,127.0.0.1:12379,127.0.0.1:22379 endpoint status -w table
echo "$(date +%s%3N),fault,leader,n1,terminate" >> "$history"
kill "$(cat "$data/n1.pid")"; sleep 5
"$root/etcdctl-linux" --endpoints=127.0.0.1:12379,127.0.0.1:22379 endpoint health
echo "$(date +%s%3N),recovery,cluster,,ok" >> "$history"
