# Reciprocal universe bounds

Compare `537a89da50f7be0e31e91ae93320f2fbe7fd0c6a` with
`6538274bafd4e332d5d1cfb84aa13e3162ddc23c`. Both release executables use
OxCaml 5.4.0-ox9 and Dune 3.22.2. The standard library revision, host, and
accepted control procedure match the
[sequential let replay](../2026_12_11_sequential_let_shadowing/README.md).

The replay of eleven direct roots finds one newly accepted module.
`Data.List.Relation.Unary.Any.Properties` previously stopped at 710:50 and
now checks all 246 definitions. One other root succeeds in both lanes. The
nine remaining rejections reach other modules or declarations. The pinned
Agda 2.8.0 executable also checks `Any.Properties`.

The affected replay selects all 60 standard library roots whose first
diagnostic was `Any.Properties:690:3` in the
[pinned fixture census](../2026_12_11_fixture_compatibility/README.md).
It runs each root in both lanes using `agx check --diagnostics json`, four
workers, a 30-second deadline per process, and a 1 MiB output limit per
stream. It records each outcome and the first diagnostic for each rejection.

| Outcome | Before | After |
| --- | ---: | ---: |
| Accepted | 0 | 1 |
| Rejected | 60 | 59 |
| Incomplete | 0 | 0 |

Every baseline root stops at `Any.Properties:710:50`. After the fix,
54 reach `Data.List.Membership.Setoid.Properties:235:17`, four reach
`Data.List.Relation.Binary.Sublist.Heterogeneous.Properties:610:23`, and
one reaches `Data.List.Relation.Binary.Sublist.Setoid:10:1`.

The three accepted controls produce identical output and exit codes in both
lanes. Other workloads ran on the host during collection. The elapsed time
variation prevents a wall-time conclusion from this run.

| Module | Median elapsed ms, before / after | Median instructions change | Median cycles change | Median peak RSS change |
| --- | ---: | ---: | ---: | ---: |
| `Data.Nat.Base` | 68.32 / 64.49 | +0.20% | −3.30% | +0.65% |
| `Function.Bundles` | 113.25 / 108.08 | +0.02% | −4.31% | −0.27% |
| `Algebra.Bundles` | 173.46 / 201.97 | +0.14% | +0.50% | −0.51% |

[Control samples](samples.csv) · [Direct replay](direct_replay.csv) ·
[Affected replay](affected_replay.csv)

See [decision 0329](../../../decisions/0329_reciprocal_universe_bounds.md)
for the inference rule and test cases.
