# Etcd Distributed Storage Intelligence Framework

## English

This repository contains a deterministic, observation-driven control layer for
etcd storage experiments. It keeps etcd's consistency semantics unchanged and
turns runtime observations into bounded decisions for admission, Raft evidence,
MVCC compaction, watch scheduling, lease expiry, and quorum-safe maintenance.

Implemented capabilities include hysteretic read/write admission, request-stage
evidence from proposal through WAL and apply, runtime pressure-aware compaction
planning, runtime lag-aware Watch response scheduling, pressure-fed Lease expiry
budgets, resumable quorum checks, and deterministic three-node recovery evidence.

### Architecture

```mermaid
flowchart LR
    O[etcd runtime observations] --> A[Admission]
    O --> R[Raft evidence tracer]
    O --> M[MVCC compaction planner]
    O --> W[Watch scheduler]
    O --> L[Lease budget]
    O --> Q[Quorum maintenance guard]
    A --> E[Bounded control decisions]
    R --> E
    M --> E
    W --> E
    L --> E
    Q --> E
    E --> X[Tests and reproducible experiment evidence]
```

The framework is an observation/control boundary: authoritative etcd state
remains in the existing server subsystems, while decisions and evidence are
bounded, deterministic, and independently testable.

```text
go test ./server/intelligence
pwsh ./scripts/final_acceptance.ps1
```

The acceptance script validates executable tests and preserved JSON/CSV evidence.
Race testing is configured in `.github/workflows/intelligence-framework.yaml`.
Three preserved recovery runs completed successfully in 7390–7605 ms (mean
7489.33 ms). These are small reproducible engineering experiments, not claims
of production capacity or scientific generalization. Post-audit runtime
integration evidence is recorded in
`experiments/raw/audit-integration-evidence.md`.

## 中文

本项目是一个面向 etcd 的确定性、观测驱动存储智能框架。它不改变 etcd
的一致性语义，而是根据运行时观测，为准入控制、Raft 证据、MVCC 压缩、
Watch 调度、Lease 过期治理和 Quorum 安全维护提供有界决策。

已实现带滞回的读写公平准入、Proposal/WAL/Apply 证据追踪、运行时压力感知压缩
规划、Revision Lag 感知 Watch 响应调度、压力反馈 Lease 过期预算、可恢复 Quorum 检查，以及三
节点 Leader 故障恢复实验记录。

```text
go test ./server/intelligence
pwsh ./scripts/final_acceptance.ps1
```

验收脚本会执行测试并校验保存的 JSON/CSV 证据。Race Detector 已配置在
`.github/workflows/intelligence-framework.yaml` 中。本项目定位为实习求职和
GitHub 开源工程交付；实验是小规模、可复现的工程验证，不代表生产容量或
SCI 研究结论。
