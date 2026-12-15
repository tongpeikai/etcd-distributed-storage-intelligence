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
- [ ] Complete Linux package/E2E acceptance across all remaining scenarios

Latest evidence work: `scripts/final_acceptance.ps1` now executes the
intelligence unit and race tests and validates preserved snapshot, recovery,
and request-history contents. The Windows Go toolchain cannot run the race
gate because CGO is disabled and no native `gcc` is installed; WSL has `gcc`
but no Go toolchain. The same gate is defined for Ubuntu in
`.github/workflows/intelligence-framework.yaml`.

The checked items are implemented in commits after `357f3fa`; unchecked items
remain intentionally visible rather than represented as completed.
