# Admission concurrent load

Three fresh three-node Linux clusters ran the same 20 concurrent writes followed by 20 concurrent reads through the v3 client path. All 120 operations succeeded.

| Run | Writes (ms) | Reads (ms) | Total (ms) | Successful |
| --- | ---: | ---: | ---: | --- |
| 1 | 66 | 53 | 119 | true |
| 2 | 52 | 60 | 112 | true |
| 3 | 63 | 54 | 117 | true |

Raw results: `admission-load-1.json`, `admission-load-2.json`, `admission-load-3.json`. This is a short functional load check, not a saturation benchmark.
