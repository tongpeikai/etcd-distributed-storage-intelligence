#!/usr/bin/env bash
set -euo pipefail
root="$HOME/etcd-fresh/dist"
chmod +x "$root/etcd-linux" "$root/etcdctl-linux"
data="${ETCD_INTELLIGENCE_SMOKE_DATA:-$HOME/etcd-intelligence-smoke}"
base_port="${ETCD_INTELLIGENCE_PORT_BASE:-2379}"
rm -rf "$data"; mkdir -p "$data"
history="$data/request-history.csv"
echo 'timestamp_ms,operation,key,value,result' > "$history"
client1=$base_port; peer1=$((client1+1))
client2=$((base_port+10000)); peer2=$((client2+1))
client3=$((base_port+20000)); peer3=$((client3+1))
for n in 1 2 3; do
  client=$((base_port+(n-1)*10000)); peer=$((client+1))
  eval "client$n=$client"
  eval "peer$n=$peer"
  "$root/etcd-linux" --name "n$n" --data-dir "$data/n$n" \
    --listen-client-urls "http://127.0.0.1:$client" --advertise-client-urls "http://127.0.0.1:$client" \
    --listen-peer-urls "http://127.0.0.1:$peer" --initial-advertise-peer-urls "http://127.0.0.1:$peer" \
    --initial-cluster "n1=http://127.0.0.1:$peer1,n2=http://127.0.0.1:$peer2,n3=http://127.0.0.1:$peer3" \
    --initial-cluster-state new --initial-cluster-token intelligence-smoke >"$data/n$n.log" 2>&1 &
  echo $! >"$data/n$n.pid"
done
trap 'kill $(cat "$data"/*.pid) 2>/dev/null || true' EXIT
export ETCDCTL_API=3
for i in {1..30}; do "$root/etcdctl-linux" --endpoints=127.0.0.1:$client1 endpoint health >/dev/null 2>&1 && break; sleep 1; done
"$root/etcdctl-linux" --endpoints=127.0.0.1:$client1,127.0.0.1:$client2,127.0.0.1:$client3 put smoke-key smoke-value
echo "$(date +%s%3N),put,smoke-key,smoke-value,ok" >> "$history"
test "$("$root/etcdctl-linux" --endpoints=127.0.0.1:$client1 get smoke-key --print-value-only)" = smoke-value
echo "$(date +%s%3N),get,smoke-key,smoke-value,ok" >> "$history"
"$root/etcdctl-linux" --endpoints=127.0.0.1:$client1,127.0.0.1:$client2,127.0.0.1:$client3 endpoint status -w table
echo "$(date +%s%3N),fault,leader,n1,terminate" >> "$history"
kill "$(cat "$data/n1.pid")"; sleep 5
"$root/etcdctl-linux" --endpoints=127.0.0.1:$client2,127.0.0.1:$client3 endpoint health
echo "$(date +%s%3N),recovery,cluster,,ok" >> "$history"
