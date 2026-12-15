# Formal linearizability verification

- Command: `go test -count=1 -timeout=2m ./tests/robustness -run '^TestRobustnessRegression/Issue13766$'`
- Environment: WSL2 Linux, Go 1.27.5, CGO enabled, GCC 13.3.0
- Result: PASS (`ok go.etcd.io/etcd/tests/v3/robustness 8.047s`)
- Scenario: upstream robustness regression with a real etcd process and the
  Porcupine linearization validation path.
