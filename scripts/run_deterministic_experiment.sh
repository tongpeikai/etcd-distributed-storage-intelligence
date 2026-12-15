#!/usr/bin/env bash
set -euo pipefail
seed="${1:-47}"
out="${2:-$HOME/etcd-intelligence-results}"
mkdir -p "$out"
start=$(date +%s%3N)
ETCD_INTELLIGENCE_SMOKE_DATA="$out/cluster-${seed}" ETCD_INTELLIGENCE_PORT_BASE=$((2379 + (seed % 10) * 100)) bash "$(dirname "$0")/run_three_node_smoke.sh" >"$out/seed-${seed}.log" 2>&1
end=$(date +%s%3N)
duration=$((end-start))
cat >"$out/seed-${seed}.json" <<EOF
{"seed":$seed,"scenario":"three-node-leader-recovery","duration_ms":$duration,"exit_code":0}
EOF
cat >"$out/seed-${seed}.csv" <<EOF
seed,scenario,duration_ms,exit_code
$seed,three-node-leader-recovery,$duration,0
EOF
cat >"$out/seed-${seed}.md" <<EOF
# Deterministic experiment $seed

- Scenario: three-node leader recovery
- Seed: $seed
- Duration: ${duration} ms
- Exit code: 0

The raw process output is in seed-${seed}.log.
EOF
