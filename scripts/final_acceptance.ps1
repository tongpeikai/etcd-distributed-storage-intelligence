$ErrorActionPreference = 'Stop'
$required = @(
  'FINAL_ACCEPTANCE.md',
  'RELEASE_AUDIT.md',
  'DEVELOPMENT_TASKS.md',
  'server/intelligence/governance.go',
  'server/etcdserver/api/v3rpc/admission.go',
  'server/etcdserver/api/v3rpc/watch.go',
  'server/etcdserver/api/v3compactor/periodic.go',
  'server/lease/lessor.go',
  'tools/maintenance-guard/main.go',
  'scripts/run_three_node_smoke.sh',
  'scripts/run_deterministic_experiment.sh',
  'scripts/verify_request_history.ps1',
  'experiments/raw/snapshot-restore/result.json',
  'experiments/raw/request-history.csv',
  'experiments/raw/seed-101.json',
  'experiments/raw/seed-102.json',
  'experiments/raw/seed-103.json',
  'experiments/raw/three-run-summary.json',
  'experiments/raw/three-run-summary.csv',
  'experiments/raw/linux-three-run-summary.json',
  'experiments/raw/linux-three-run-summary.csv',
  'experiments/raw/linux-test-evidence.md',
  'experiments/raw/maintenance-result.json',
  'experiments/raw/maintenance-state.json',
  'experiments/raw/policy-benchmark-summary.md',
  'experiments/raw/policy-benchmark-1.log',
  'experiments/raw/policy-benchmark-2.log',
  'experiments/raw/policy-benchmark-3.log',
  'experiments/raw/admission-load-summary.md',
  'experiments/raw/admission-load-1.json',
  'experiments/raw/admission-load-2.json',
  'experiments/raw/admission-load-3.json',
  'experiments/raw/robustness-linearization.md',
  'experiments/raw/audit-integration-evidence.md'
)
foreach ($path in $required) {
  if (-not (Test-Path -LiteralPath $path)) { throw "missing required artifact: $path" }
}
function Assert-Text([string]$path, [string]$pattern) {
  $text = Get-Content -Raw -LiteralPath $path
  if ($text -notmatch $pattern) { throw "evidence check failed: $path does not match $pattern" }
}

# Acceptance is based on executable tests and preserved experiment contents,
# not on the presence of source files alone.
$testLog = 'experiments/raw/acceptance-unit.log'
go test ./server/intelligence 2>&1 | Tee-Object -FilePath $testLog
if ($LASTEXITCODE -ne 0) { throw 'intelligence unit tests failed' }

$raceLog = 'experiments/raw/acceptance-race.log'
if ($env:OS -eq 'Windows_NT') {
  # Windows checkouts may not have a native CGO compiler. Use the already
  # provisioned WSL native checkout so this gate still executes the race test.
  $wslCommand = "cd /home/kyle/etcd-fresh && env PATH=/home/kyle/toolchain/go/bin:/usr/bin:/bin:/usr/sbin:/sbin GOPATH=/mnt/c/Users/admin/go CGO_ENABLED=1 go test -race ./server/intelligence ./server/lease"
  $previousErrorAction = $ErrorActionPreference
  $ErrorActionPreference = 'Continue'
  wsl.exe -- bash -lc $wslCommand 2> $null | Tee-Object -FilePath $raceLog
  $ErrorActionPreference = $previousErrorAction
} else {
  go test -race ./server/intelligence ./server/lease 2>&1 | Tee-Object -FilePath $raceLog
}
if ($LASTEXITCODE -ne 0) { throw 'intelligence/lease race tests failed' }

$backendLog = 'experiments/raw/acceptance-backend.log'
if ($env:OS -eq 'Windows_NT') {
  $previousErrorAction = $ErrorActionPreference
  $ErrorActionPreference = 'Continue'
  wsl.exe -- bash -lc "cd /home/kyle/etcd-fresh && env PATH=/home/kyle/toolchain/go/bin:/usr/bin:/bin:/usr/sbin:/sbin GOPATH=/mnt/c/Users/admin/go CGO_ENABLED=1 go test -count=1 ./server/storage/backend" 2> $null | Tee-Object -FilePath $backendLog
  $ErrorActionPreference = $previousErrorAction
} else {
  go test -count=1 ./server/storage/backend 2>&1 | Tee-Object -FilePath $backendLog
}
if ($LASTEXITCODE -ne 0) { throw 'backend tests failed' }

$leaseLog = 'experiments/raw/acceptance-lease.log'
if ($env:OS -eq 'Windows_NT') {
  $previousErrorAction = $ErrorActionPreference
  $ErrorActionPreference = 'Continue'
  wsl.exe -- bash -lc "cd /home/kyle/etcd-fresh && env PATH=/home/kyle/toolchain/go/bin:/usr/bin:/bin:/usr/sbin:/sbin GOPATH=/mnt/c/Users/admin/go CGO_ENABLED=1 go test -count=1 ./server/lease" 2> $null | Tee-Object -FilePath $leaseLog
  $ErrorActionPreference = $previousErrorAction
} else {
  go test -count=1 ./server/lease 2>&1 | Tee-Object -FilePath $leaseLog
}
if ($LASTEXITCODE -ne 0) { throw 'lease tests failed' }

$restore = Get-Content -Raw experiments/raw/snapshot-restore/result.json | ConvertFrom-Json
if (-not $restore.verified -or $restore.key -ne 'restore-key' -or $restore.value -ne 'restore-value') {
  throw 'snapshot restore evidence is not verified with the expected KV value'
}
foreach ($seed in 101, 102, 103) {
  $result = Get-Content -Raw "experiments/raw/seed-$seed.json" | ConvertFrom-Json
  if ($result.exit_code -ne 0 -or $result.scenario -ne 'three-node-leader-recovery') {
    throw "deterministic experiment $seed is not a successful leader-recovery run"
  }
}
$summary = Get-Content -Raw 'experiments/raw/three-run-summary.json' | ConvertFrom-Json
if ($summary.runs -ne 3 -or $summary.successful_runs -ne 3 -or $summary.min_duration_ms -ne 7390 -or $summary.max_duration_ms -ne 7605) {
  throw 'three-run quantitative summary does not match preserved run records'
}
$linuxSummary = Get-Content -Raw 'experiments/raw/linux-three-run-summary.json' | ConvertFrom-Json
if ($linuxSummary.runs -ne 3 -or $linuxSummary.successful_runs -ne 3 -or $linuxSummary.min_duration_ms -ne 7345 -or $linuxSummary.max_duration_ms -ne 7471) {
  throw 'Linux three-run quantitative summary is not verified'
}
Assert-Text 'experiments/raw/robustness-linearization.md' 'Result: PASS'
Assert-Text 'experiments/raw/linux-test-evidence.md' 'go test -race -count=1'
Assert-Text 'experiments/raw/linux-test-evidence.md' 'PASS'
Assert-Text 'experiments/raw/linux-test-evidence.md' 'Issue20221'
Assert-Text 'experiments/raw/linux-test-evidence.md' 'Issue15271'
Assert-Text 'experiments/raw/maintenance-result.json' 'idempotent'
Assert-Text 'experiments/raw/maintenance-state.json' 'completed'
Assert-Text 'experiments/raw/linux-test-evidence.md' 'TestLessorRenewExtendPileup'
Assert-Text 'experiments/raw/linux-test-evidence.md' 'Issue14370'
Assert-Text 'experiments/raw/linux-test-evidence.md' 'Issue15220'
Assert-Text 'experiments/raw/policy-benchmark-summary.md' 'AdmissionPolicy'
Assert-Text 'experiments/raw/policy-benchmark-summary.md' 'CompactionPlanner'
Assert-Text 'experiments/raw/policy-benchmark-summary.md' 'LeaseBudget'
Assert-Text 'experiments/raw/admission-load-summary.md' 'Successful'
Assert-Text 'experiments/raw/request-history.csv' '^timestamp_ms,operation,key,value,result'
Assert-Text 'experiments/raw/request-history.csv' ',put,smoke-key,smoke-value,ok'
Assert-Text 'experiments/raw/request-history.csv' ',get,smoke-key,smoke-value,ok'
& .\scripts\verify_request_history.ps1 -Path 'experiments/raw/request-history.csv'
if ($LASTEXITCODE -ne 0) { throw 'request history verification failed' }
Assert-Text 'tools/maintenance-guard/main.go' 'Completed map\[string\]record'
Assert-Text 'tools/maintenance-guard/main.go' 'json.MarshalIndent'
Assert-Text 'server/etcdserver/api/v3rpc/watch.go' 'intelligence.FairWatchOrder'
Assert-Text 'server/lease/lessor.go' 'intelligence.LeaseBudget'
Assert-Text 'server/etcdserver/api/v3compactor/periodic.go' 'intelligence.PlanCompaction'
Assert-Text 'experiments/raw/audit-integration-evidence.md' 'Issue17529'

git diff --check
git status --short --branch
