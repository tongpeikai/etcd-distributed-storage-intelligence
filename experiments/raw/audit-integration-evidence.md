# Post-audit runtime integration evidence

These runs were performed after the three runtime integrations, using the
rebuilt Linux etcd binary. Existing unrelated evidence was reused.

- Watch scheduler unit: `TestFairWatchResponsesOrdersLagAndRotates` — PASS.
- Watch affected robustness scenario: `Issue20221` (network blackhole,
  watch/snapshot recovery) — PASS, 7.596s.
- Watch slow-response scenario: `Issue17529` — PASS, 0.221s.
- Watch affected Race target: v3rpc focused tests — PASS, 1.031s.
- Lease affected robustness scenario: `Issue15220` (combined
  KV/delete/lease/watch crash recovery) — PASS, 4.388s.
- Compactor affected robustness scenario: `Issue17780` (compaction failpoint
  recovery) — PASS, 1.085s.
- Lease/Compactor focused package tests and Race targets — PASS.

Static runtime-path checks in the audited source now show:

- `watch.go` calls `intelligence.FairWatchOrder` between MVCC delivery and
  gRPC send, with duplicate-watch batches retaining channel order.
- `lessor.go` calls `intelligence.LeaseBudget` while calculating the real
  expiry scan limit from lease backlog and server pressure.
- `periodic.go` calls `intelligence.PlanCompaction` before the real compact
  request and uses its pressure/quota decision to defer compaction.
