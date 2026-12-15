# Intelligence Framework Change Log

## Unreleased

- Added executable evidence checks for snapshot restore, request history, and
  deterministic recovery records.
- Added quantitative three-run recovery summaries in CSV, JSON, and Markdown.
- Added bilingual framework documentation and an Ubuntu CI race-test gate.
- Expanded deterministic tests for sampling loss, apply bottlenecks, compaction,
  watch ordering, lease budgets, and maintenance safety.
- Restored the Linux Go 1.27.5/CGO test path and recorded passing Race,
  package, three-node recovery, and upstream robustness linearization evidence.

- Added deterministic governance primitives and focused unit tests under
  `server/intelligence`.
- Added explicit documentation of integration and experiment limitations.
