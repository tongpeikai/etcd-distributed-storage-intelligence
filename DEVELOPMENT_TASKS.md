# Local development tasks

- [x] Watch stream bounded response/event memory budget and explicit recovery close
- [x] Lease expiry queue feedback with starvation floor
- [x] Quorum-aware maintenance and isolated snapshot tool
- [x] Deterministic three-node recovery report runner
- [x] Admission Apply/Backend pressure and fair read/write scheduling
- [x] Raft Apply and WAL batch evidence
- [x] MVCC maximum deferral protection
- [x] Unified experiment records, request-history checker, README/CI/report delivery
- [x] Linux Race run, package tests, and formal robustness linearization scenario
- [x] Complete Linux package/E2E acceptance across representative remaining scenarios

Latest evidence work: `scripts/final_acceptance.ps1` now executes the
intelligence unit and race tests and validates preserved snapshot, recovery,
and request-history contents. The WSL2 native copy now has Go 1.27.5, CGO, and
GCC; Linux Race, package, integration, robustness, and three-node evidence are
preserved under `experiments/raw`. The Windows-only Race limitation remains
local and does not invalidate the Linux evidence path.

The checked items are implemented in commits after `357f3fa`; each checked
item has a preserved command result or raw experiment artifact.
