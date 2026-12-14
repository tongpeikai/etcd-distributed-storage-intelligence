# Etcd Distributed Storage Intelligence Framework

This package is an experimental control-plane core under `server/intelligence`.
It is intentionally deterministic and observation-driven: it never changes Raft
membership, MVCC revisions, lease TTL semantics, or watch event ordering.

## Current scope

The package provides bounded admission with hysteresis, evidence-aware request
tracing, load-sensitive compaction planning, fair watch ordering, lease expiry
budgets, quorum-safe maintenance planning, and deterministic experiment records.
Each policy is pure or locally stateful and can be integrated at a service
boundary after its caller supplies authoritative etcd observations.

## Verification

Run `go test ./server/intelligence` from the repository root. The current test
suite is unit-level. The source tree has no Git metadata in this checkout and
the host is Windows, so no Git commit identity or WSL2 three-node measurements
are claimed here. Production integration, race testing, and baseline data must
be completed before describing this as a release-ready feature.
