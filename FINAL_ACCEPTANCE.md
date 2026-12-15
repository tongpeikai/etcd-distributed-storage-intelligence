# Final acceptance matrix

This matrix is evidence-driven. A row is `PARTIAL` until the linked command
and real artifact exist; source presence alone is not acceptance.

| Area | Runtime/source evidence | Commit | Verification | Result |
|---|---|---|---|---|
| Admission pressure | `server/etcdserver/api/v3rpc/admission.go`, `server/etcdserver/v3_server.go`, `server/storage/backend/{backend.go,batch_tx.go}` | `2b002af`, `deaf02c`, `6a9c345` | `go test ./server/intelligence`; three fresh Linux three-node concurrent v3 load runs in `experiments/raw/admission-load-*` | PASS (representative load evidence) |
| Raft evidence | `server/etcdserver/{v3_server.go,raft.go,server.go}` | `52b2746` | intelligence WAL/Apply/trace tests, Linux Race matrix, and three-run leader-failure records | PASS (representative evidence) |
| MVCC compaction | `server/etcdserver/api/v3compactor/periodic.go` | `d3de3c5` | compactor package/Race tests, planner benchmark, and preserved three-run recovery records; `PlanCompaction` remains test-only | PARTIAL (runtime adaptive-batch integration not proven) |
| Watch isolation | `server/etcdserver/api/v3rpc/watch.go` | `928259a`, `2e0908a` | established-stream slow-consumer and recovery tests; Linux `Issue20221`/`Issue15271` robustness runs; `FairWatchOrder` remains test-only | PARTIAL (cross-stream policy integration not proven) |
| Lease governance | `server/lease/lessor.go`, `server/etcdserver/server.go` | `45e6aa8`, `8e0bb27` | expiry-pressure, checkpoint persistence/promote, Linux Race, and combined recovery runs; `LeaseBudget` remains test-only | PARTIAL (unified budget integration not proven) |
| Quorum maintenance | `tools/maintenance-guard/main.go`, `scripts/run_snapshot_restore_e2e.sh`, `scripts/run_maintenance_guard_e2e.sh` | `ad2468d`, `0402e18` | Snapshot Restore plus three-node maintenance snapshot/state/idempotent recovery; `experiments/raw/maintenance-{result,state}.json` | PASS |
| Deterministic faults | `scripts/run_three_node_smoke.sh`, `scripts/run_deterministic_experiment.sh`, `experiments/raw/robustness-linearization.md` | `e9ba2ad`, `f5bd343` | Linux three-node leader failure, network blackhole, WAL persistence failpoint, combined KV/Lease/Watch recovery, and upstream Porcupine command | PASS (representative fault evidence) |
| Documentation/CI | `Documentation/intelligence-framework.md`, `INTELLIGENCE_FRAMEWORK_README.md`, `CHANGELOG-intelligence.md`, `.github/workflows/intelligence-framework.yaml` | various | `pwsh ./scripts/final_acceptance.ps1`; preserved CSV/JSON/Markdown reports and CI race path | PASS (Linux-native gate; Windows host limitation documented) |

The executable acceptance command is `pwsh ./scripts/final_acceptance.ps1`. It
runs the intelligence unit tests, backend and lease package tests, runs the race-enabled test target, checks
the snapshot KV result, validates all three preserved recovery records, and
checks request-history and maintenance state-machine evidence. No row is
marked complete without a reproducible command and preserved output.
`scripts/verify_request_history.ps1` checks the preserved request ordering and
the observed value across the leader fault/recovery boundary; it is a
deterministic history sanity check, not a substitute for the full robustness
linearizability checker.
The CI workflow additionally materializes the repository's native client
example test paths and runs the v3rpc, MVCC, and compactor package tests.
It also runs `go test -race ./server/intelligence ./server/lease` for the
changed governance packages and `go vet` for the same packages.
