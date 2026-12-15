# Linux test evidence

Environment: WSL2 native filesystem `/home/kyle/etcd-fresh`, Go 1.27.5,
`CGO_ENABLED=1`, GCC 13.3.0.

- `go test -race ./server/intelligence ./server/lease` — PASS
- `go test -race -count=1 ./server/intelligence ./server/lease ./server/etcdserver/api/v3rpc ./server/storage/mvcc ./server/etcdserver/api/v3compactor ./server/storage/backend` — PASS
- `go test -count=1 ./server/etcdserver/api/v3rpc ./server/storage/mvcc ./server/etcdserver/api/v3compactor ./server/storage/backend` — PASS
- `go test -tags=integration -count=1 ./tests/common -run 'TestKVPut$'` — PASS
- `go test ./tools/maintenance-guard` — PASS
- `go vet ./tools/maintenance-guard` — PASS
- `go test -count=1 -timeout=2m ./tests/robustness -run '^TestRobustnessRegression/Issue13766$'` — PASS
- `go test -count=1 -timeout=4m ./tests/robustness -run '^TestRobustnessRegression/Issue20221$'` — PASS (blackhole until snapshot)
- `go test -count=1 -timeout=4m ./tests/robustness -run '^TestRobustnessRegression/Issue15271$'` — PASS (network blackhole/watch recovery)
- `bash scripts/run_maintenance_guard_e2e.sh /home/kyle/etcd-maintenance-e2e` — PASS (three-node quorum check, persisted snapshot/state, idempotent recovery)
- `go test -count=1 ./server/lease -run 'TestLessorRenewExtendPileup|TestLessorCheckpointsRestoredOnPromote|TestLessorCheckpointPersistenceAfterRestart'` — PASS (expiry pressure and recovery)
- `go test -count=1 -timeout=4m ./tests/robustness -run '^TestRobustnessRegression/Issue14370$'` — PASS (WAL save/persistence failpoint recovery)
- `go test -count=1 -timeout=4m ./tests/robustness -run '^TestRobustnessRegression/Issue15220$'` — PASS (combined KV/delete/lease/watch crash recovery)
