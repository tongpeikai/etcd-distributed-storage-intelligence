# Final acceptance matrix

This matrix is evidence-driven. A row is `PARTIAL` until the linked command
and real artifact exist; source presence alone is not acceptance.

| Area | Runtime/source evidence | Commit | Verification | Result |
|---|---|---|---|---|
| Admission pressure | `server/etcdserver/api/v3rpc/admission.go`, `server/etcdserver/v3_server.go`, `server/storage/backend/{backend.go,batch_tx.go}` | `2b002af`, `deaf02c`, `6a9c345` | `go test ./server/intelligence`; gRPC load experiment required | PARTIAL |
| Raft evidence | `server/etcdserver/{v3_server.go,raft.go,server.go}` | `52b2746` | batch WAL/Apply evidence test and leader-failure experiment required | PARTIAL |
| MVCC compaction | `server/etcdserver/api/v3compactor/periodic.go` | `d3de3c5` | compactor tests and fixed/adaptive three-run data required | PARTIAL |
| Watch isolation | `server/etcdserver/api/v3rpc/watch.go` | `928259a`, `2e0908a` | established-stream slow-consumer and recovery test required | PARTIAL |
| Lease governance | `server/lease/lessor.go`, `server/etcdserver/server.go` | `45e6aa8`, `8e0bb27` | expiry storm and leader-switch data required | PARTIAL |
| Quorum maintenance | `tools/maintenance-guard/main.go`, `scripts/run_snapshot_restore_e2e.sh` | `ad2468d`, `0402e18` | `wsl.exe bash scripts/run_snapshot_restore_e2e.sh /home/kyle/etcd-restore-e2e`; `experiments/raw/snapshot-restore/result.json` | PARTIAL (restore verified; maintenance state-machine coverage remains) |
| Deterministic faults | `scripts/run_three_node_smoke.sh`, `scripts/run_deterministic_experiment.sh` | `e9ba2ad`, `f5bd343` | network/disk faults and linearizability history required | PARTIAL |
| Documentation/CI | `Documentation/intelligence-framework.md`, `CHANGELOG-intelligence.md` | various | bilingual README, CI, raw reports required | PARTIAL |

No row is marked complete without a reproducible command and preserved output.
