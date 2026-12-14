# Three-node smoke experiment

This report records an actual local WSL2 run on 2026-12-14. The binaries were
built from the current checkout with the Linux Go toolchain and ran as three
independent processes with separate data directories and ports.

Observed results:

- all three endpoints became healthy;
- a write/read round trip for `smoke-key` returned `smoke-value`;
- endpoint status showed one leader and two followers, all at Raft index 10;
- after terminating the first node, both remaining endpoints successfully
  committed health-check proposals in about 1.23 ms and 1.28 ms.

This is a functional smoke result, not a performance benchmark. It does not
claim the seven requested mechanisms are complete or quantify a baseline.
