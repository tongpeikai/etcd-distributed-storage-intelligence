# Intelligence policy benchmark

Three identical short runs (`go test -run '^$' -bench 'Benchmark(AdmissionPolicy|CompactionPlanner|LeaseBudget)$' -benchtime=100ms -count=1`) on Windows amd64, Intel Core Ultra 7 270K Plus. These are mechanism-level measurements, not cluster throughput claims.

| Policy | Run 1 ns/op | Run 2 ns/op | Run 3 ns/op |
| --- | ---: | ---: | ---: |
| AdmissionPolicy | 33.70 | 32.82 | 33.39 |
| CompactionPlanner | 0.1578 | 0.1611 | 0.1308 |
| LeaseBudget | 0.1972 | 0.1932 | 0.1776 |

Raw outputs: `policy-benchmark-1.log`, `policy-benchmark-2.log`, `policy-benchmark-3.log`.
