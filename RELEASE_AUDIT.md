# Release audit

Audit scope: local source, tracked evidence, scripts, and the final local
commit. No GitHub, tag, release, or external CI claim was made.

## Verdict

`AUDIT_FAIL — NOT_READY_FOR_GITHUB_RELEASE`

The project has substantial real implementation and validation evidence, but
three advertised intelligence policies are not proven to be in the runtime
path. This is a release-blocking correctness-of-description issue, not an
environment or test flake.

## Seven-contribution review

| Area | Audit conclusion |
| --- | --- |
| Admission | Runtime-connected through the v3 RPC admission path; unit, Linux Race, and three fresh three-node concurrent load runs pass. |
| Raft | Runtime WAL/Apply trace calls are present in `v3_server.go`, `raft.go`, and `server.go`; leader-failure records and formal robustness evidence pass. |
| MVCC | Periodic compactor pressure deferral is runtime-connected and tests pass, but `intelligence.PlanCompaction` is only referenced by governance tests. Adaptive batch/runtime integration is not proven. |
| Watch | Slow-consumer/memory-budget recovery logic is runtime-connected and robustness scenarios pass, but `intelligence.FairWatchOrder` is only referenced by governance tests. Cross-stream policy scheduling is not proven. |
| Lease | Expiry queue pressure and checkpoint/recovery logic are runtime-connected and targeted tests pass, but `intelligence.LeaseBudget` is only referenced by governance tests. Unified budget integration is not proven. |
| Quorum | `maintenance-guard` has runtime three-node evidence for quorum safety, persisted state, snapshot, and idempotent recovery; Snapshot Restore KV verification is preserved. |
| Deterministic faults | Leader failure, network blackhole, WAL persistence failpoint, combined KV/Lease/Watch recovery, request-history checks, and Porcupine robustness validation have preserved evidence. |

## Quantitative evidence

- Linux leader-recovery runs: 7,345–7,471 ms, three successful runs.
- Existing recovery records: 7,390–7,605 ms, three successful runs.
- Admission load: three fresh clusters, 20 writes + 20 reads each; total 119/112/117 ms; all operations successful.
- Policy microbenchmarks: Admission 32.82–33.70 ns/op; compaction planner 0.1308–0.1611 ns/op; lease budget 0.1776–0.1972 ns/op.
- These are absolute observations and correctness counts, not claimed percentage improvements or baseline comparisons.

## Verification reused

- Linux Race matrix covers intelligence, lease, v3rpc, MVCC, compactor, and backend.
- Linux integration `TestKVPut`, maintenance-guard tests/vet, Snapshot Restore, three-node smoke, and formal robustness/Porcupine scenarios are recorded.
- The final acceptance script passed locally using WSL for CGO-dependent gates.
- The request-history script is explicitly a sanity check; it is not treated as a substitute for the formal linearizability checker.

## Engineering and packaging review

- Generated protobuf files were not hand-edited; no new proto fields were added.
- README, bilingual framework documentation, architecture diagram, CHANGELOG,
  CI workflow, CSV/JSON/Markdown reports, repository LICENSE files, and
  reproducible scripts are present. No root-level NOTICE file exists; this is
  recorded as a packaging limitation rather than silently claimed present.
- Tracked experimental JSON was sanitized to remove temporary machine-specific
  absolute paths.
- No sensitive credentials or unrelated build artifacts were found in the
  release evidence reviewed.
- Working tree was clean at audit start; the pre-audit commit was `d3bcd01`.

## Required before release

Wire the intended MVCC adaptive planner, Watch cross-stream fair scheduler,
and Lease unified budget into their runtime paths, then add focused tests and
repeat only the affected evidence. Until then, the repository is suitable as
an auditable engineering snapshot but is not ready for the requested release
claim.
