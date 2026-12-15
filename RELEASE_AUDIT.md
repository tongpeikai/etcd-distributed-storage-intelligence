# Release audit

Audit scope: local source, tracked evidence, scripts, and the final local
commit. No GitHub, tag, release, or external CI claim was made.

## Verdict

`AUDIT_PASS — READY_FOR_GITHUB_RELEASE`

The three runtime integration blockers identified in the first audit were
fixed and re-reviewed with focused tests and affected robustness scenarios.

## Seven-contribution review

| Area | Audit conclusion |
| --- | --- |
| Admission | Runtime-connected through the v3 RPC admission path; unit, Linux Race, and three fresh three-node concurrent load runs pass. |
| Raft | Runtime WAL/Apply trace calls are present in `v3_server.go`, `raft.go`, and `server.go`; leader-failure records and formal robustness evidence pass. |
| MVCC | Periodic compactor now calls `intelligence.PlanCompaction` before the real compact request; focused compactor tests, Race, and `Issue17780` pass. |
| Watch | The real MVCC-to-gRPC path now batches ready responses, calls `FairWatchOrder` by Revision Lag, rotates turns, and preserves repeated-watch channel order; focused Race and `Issue20221` pass. |
| Lease | The real expiry scanner now combines lease backlog and authoritative pressure through `LeaseBudget`, retaining a minimum one-item starvation floor; focused tests and `Issue15220` pass. |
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
- Final audited commit is the current `HEAD` containing this report; the
  working tree is clean.

## Post-audit fixes

- Integrated `FairWatchOrder` into the actual response dispatch path and added
  a duplicate-watch guard after the first affected robustness run exposed an
  event-uniqueness regression.
- Integrated `LeaseBudget` into the actual expiry scan limit using lease queue
  backlog and server pressure.
- Integrated `PlanCompaction` into periodic compactor planning without adding
  extra revision sampling calls; the initial implementation's recorder side
  effect was fixed before acceptance.
- Added focused runtime evidence in
  `experiments/raw/audit-integration-evidence.md`.

Known limits remain documented: measurements are short representative checks,
not saturation or production-capacity claims; Windows uses the WSL Linux Race
path; no external CI result is claimed until GitHub runs it.
