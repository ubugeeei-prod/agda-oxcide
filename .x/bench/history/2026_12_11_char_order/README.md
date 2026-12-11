# Character order compatibility

OxCaml 5.4.0+ox release builds from `440f516` and the expected-carrier
implementation replayed the same pinned standard-library inputs with
compact diagnostics. All 13 roots had previously stopped at
`Data/Char/Properties.agda:164:13`.

| First outcome | Roots |
| --- | ---: |
| Accepted, `Data.Char` (0 definitions), `Data.Char.Instances` (1), and `Data.Char.Properties` (47) | 3 |
| Missing `Agda.Builtin.String.Properties` | 5 |
| Unsolved implicit in `Data/Vec/Properties.agda:99:54` | 2 |
| Renaming fixity in `Data/Float/Base.agda:25:35` | 2 |
| Record update in `Text/Regex/Base.agda:58:24` | 1 |

The replay baseline precedes the separate renaming fixity change.

Three accepted controls used five alternating pairs of fresh CLI
processes on Apple AArch64 with `/usr/bin/time -lp`. Each run had
successful status and byte-identical stdout across both builds.

| Workload | Definitions | Median instructions, baseline → candidate | Median peak RSS bytes, baseline → candidate |
| --- | ---: | ---: | ---: |
| `Data/Char/Base.agda` | 5 | 223,862,576 → 224,463,490 | 20,643,840 → 20,480,000 |
| `Data/Word64/Properties.agda` | 17 | 3,812,910,229 → 3,820,125,179 | 95,649,792 → 95,846,400 |
| `Relation/Binary/Construct/Closure/Reflexive/Properties.agda` | 97 | 563,559,311 → 566,109,344 | 28,295,168 → 28,180,480 |

[Raw replay](replay.csv) · [Process counters](counters.csv)
