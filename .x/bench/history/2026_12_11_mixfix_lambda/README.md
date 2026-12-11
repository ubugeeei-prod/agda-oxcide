# Mixfix lambda controls

The release binaries used OxCaml 5.4.0+ox on an Apple M5 Pro with
macOS 26.4.1. The before binary was built at `acc4fcb`. The checked inputs
were standard library `2a5a0dec0a3cb5c87468ce101388a513d39dbf10` and
agda-categories `02be9337ad5bf0dedae84cefd58b11f25b18855a`. Every
sample checked one root with `agx check --diagnostics compact --jobs 1`
and both include roots. Successful status and byte-identical checker
output were required in both runs.

The [initial wall-time samples](pilot_wall.csv) preceded the refinement
for qualified names that also start an operator. With other builds
running on the host, 15 alternating pairs gave a median paired wall-time
change of +11.34% for `Data.List.Base` and +4.39% for
`Categories.Morphism`.

The [final counter samples](release_counters.csv) compare `acc4fcb` to
`319ee22`, after the lane's native and formatting checks. The sampler
used one warm-up per binary and 15 alternating pairs for each input.
It measured wall time around macOS `/usr/bin/time -l` and recorded
the check process's retired instructions, peak RSS, and involuntary
context switches. The percent columns are medians of per-pair changes.

| Control | Before median ms | After median ms | Wall | Instructions | Peak RSS |
| --- | ---: | ---: | ---: | ---: | ---: |
| `Data.List.Base` | 54.746 | 55.281 | −3.08% | +0.0235% | −0.59% |
| `Categories.Morphism` | 183.095 | 179.704 | −0.57% | −0.0016% | −0.07% |

The wall-time direction changed between runs. Retired instruction counts
were within 0.03% on both controls in the final run. The newly accepted
`Categories.Morphism.IsoEquiv` has different outcomes at baseline.
