# Conversion of partial datatype aliases

Compare `f1027784fdc2f68c7708e8baa3aff01389021e69` with
`953a5f712c390ab5222688c8577e3b13c3a8ba70`. Both release executables use
OxCaml 5.4.0-ox9 and Dune 3.22.2. The host, standard library revision, and
accepted control protocol match the
[sequential let replay](../2026_12_11_sequential_let_shadowing/README.md).

| Executable | SHA-256 |
| --- | --- |
| Baseline | `3e672e94d919edff18df16adfb2b118f3767d4c814340cbafc96382658d847b0` |
| Candidate | `795121435abb85db0c43648dcfdd03895821ac8acee84276b3c8d7104ded560b` |

In the eleven-root direct replay, seven roots move their first diagnostic
from `Data.List.Membership.Setoid.Properties:248:15` to 333:31. Two roots
retain a different first diagnostic, and two remain accepted.

The affected replay selects all 54 standard library roots whose first
diagnostic was 248:15 in the
[blocked prefix replay](../2026_12_11_blocked_list_prefix/README.md).
All 54 move to the cartesian-product comparison at 333:31. Both lanes
have 54 rejections, zero accepted roots, and zero incomplete checks.
The replay uses four workers, a 30-second deadline per process, and a
1 MiB output limit per stream.

All three accepted controls produce identical output and exit codes.
Other workloads ran on the host, and the changes in elapsed time vary
across the controls.

| Module | Median elapsed ms, before / after | Median instructions change | Median cycles change | Median peak RSS change |
| --- | ---: | ---: | ---: | ---: |
| `Data.Nat.Base` | 71.78 / 66.35 | −0.99% | −4.24% | +0.04% |
| `Function.Bundles` | 107.11 / 102.84 | +0.07% | −4.01% | −0.18% |
| `Algebra.Bundles` | 126.21 / 134.78 | +0.34% | +0.58% | +0.23% |

[Control samples](samples.csv) · [Direct replay](direct_replay.csv) ·
[Affected replay](affected_replay.csv)

See [decision 0340](../../../decisions/0340_compare_partial_datatype_aliases.md)
for the conversion rule and case coverage.
