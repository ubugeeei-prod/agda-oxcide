# Qualified file alias checks

Release agx before and after the change used pinned OxCaml 5.4.0+ox and
revision `2cdd5aa` as the baseline. Both ran against the standard library
revision `2a5a0dec0a3cb5c87468ce101388a513d39dbf10` on an Apple M5 Pro
running macOS 26.4.1. Each fresh process ran
`agx check --diagnostics compact --jobs 1 --include <stdlib> <file>`.
One warm-up per executable preceded 15 alternating before-and-after pairs
per file. The sampler timed process startup through exit and verified
successful status and identical combined output on every run.

| Control | Before median ms | After median ms | Median paired change |
| --- | ---: | ---: | ---: |
| `Data.List.Base` | 59.341 | 56.541 | −5.73% |
| `Data.List.Kleene.Base` | 49.005 | 50.405 | +0.39% |

These observations include the import graph and host load. The newly
accepted `Data.List.Kleene.AsList` has a different outcome at baseline.
[Raw wall time samples](accepted_checks.csv)
