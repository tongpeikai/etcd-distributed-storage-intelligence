$ErrorActionPreference = 'Stop'
$required = @(
  'FINAL_ACCEPTANCE.md',
  'DEVELOPMENT_TASKS.md',
  'server/intelligence/governance.go',
  'server/etcdserver/api/v3rpc/admission.go',
  'server/etcdserver/api/v3rpc/watch.go',
  'server/etcdserver/api/v3compactor/periodic.go',
  'server/lease/lessor.go',
  'tools/maintenance-guard/main.go',
  'scripts/run_three_node_smoke.sh',
  'scripts/run_deterministic_experiment.sh'
)
foreach ($path in $required) {
  if (-not (Test-Path -LiteralPath $path)) { throw "missing required artifact: $path" }
}
go test ./server/intelligence
git diff --check
git status --short --branch
