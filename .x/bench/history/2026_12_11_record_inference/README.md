# Record inference controls

Both release binaries used pinned OxCaml 5.4.0+ox and baseline `537a89d`.
The fixtures are the standard library at
`2a5a0dec0a3cb5c87468ce101388a513d39dbf10` and agda-categories at
`02be9337ad5bf0dedae84cefd58b11f25b18855a`. An Apple M5 Pro
running macOS 26.4.1 ran each input with
`agx check --diagnostics compact --jobs 1` and both include roots.
The sampler required matching successful status and byte-identical combined
output. It ran 15 alternating pairs per workload after one warm-up per binary.

| Control | Before median ms | After median ms | Median paired change |
| --- | ---: | ---: | ---: |
| `Data.List.Base` | 67.941 | 69.835 | −4.59% |
| `Categories.Morphism` | 288.647 | 259.659 | +4.67% |

The column medians and the medians of per-pair ratios point in different
directions on this shared host. The timings include process startup and
all transitive imports. They do not establish a speed change. The new
inference path advances the diagnostic of `Categories.Morphism.IsoEquiv`,
whose outcomes differ across these binaries.
[Raw wall time samples](accepted_checks.csv)
