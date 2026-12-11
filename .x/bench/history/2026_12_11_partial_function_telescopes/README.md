# Conversion of partial function telescopes

Compare `352af344f85e883fb6f4b4d6e8e132b71509d57a` with
`cf4c7921799c8097da6a6d38fde26186b461926e`. Both release executables use
OxCaml 5.4.0-ox9 and Dune 3.22.2. The host, standard library revision, and
accepted control protocol match the
[sequential let replay](../2026_12_11_sequential_let_shadowing/README.md).

| Executable | SHA-256 |
| --- | --- |
| Baseline | `838e8345f042d11a647a45e457eb1086950f8e321249141186d49612862f3f9f` |
| Candidate | `8e0b485dc0e4af5cdcd8aaf770a5c641d121526ef53266b72a9afa46ed297b3d` |

The affected replay selects the 54 standard library roots previously
stopping at `Data.List.Membership.Setoid.Properties:333:31` in the
[partial datatype alias replay](../2026_12_11_partial_datatype_aliases/README.md).
It uses four workers, a 30-second deadline per check, and a 1 MiB output
limit per stream. The baseline replays the same diagnostic in all 54 roots.
The candidate checks all 451 definitions of `Setoid.Properties` and reaches
new first diagnostics in the other 53 roots. Every check completes.

| Candidate first diagnostic | Roots |
| --- | ---: |
| `Data.List.Membership.Propositional.Properties:404:5` | 36 |
| `Data.List.Relation.Binary.Permutation.Setoid.Properties:152:25` | 15 |
| `Data.List.Relation.Unary.Enumerates.Setoid.Properties:92:13` | 1 |
| `Data.List.Relation.Binary.Sublist.Heterogeneous.Properties:610:23` | 1 |

In the eleven-root direct replay, two roots stay accepted and two retain the
same first diagnostic. Of the seven roots that hit the predicate comparison,
one becomes accepted and six reach another diagnostic.

All three accepted controls produce identical output and exit codes. The
host ran other workloads during collection. The elapsed and cycle differences
are recorded alongside retired instructions and peak RSS.

| Module | Median elapsed ms, before / after | Median instructions change | Median cycles change | Median peak RSS change |
| --- | ---: | ---: | ---: | ---: |
| `Data.Nat.Base` | 32.75 / 33.86 | +0.08% | +9.52% | +0.16% |
| `Function.Bundles` | 84.94 / 102.83 | +0.56% | +4.33% | +0.36% |
| `Algebra.Bundles` | 76.84 / 83.49 | +0.07% | +1.69% | +0.15% |

[Control samples](samples.csv) · [Direct replay](direct_replay.csv) ·
[Affected replay](affected_replay.csv)

See [decision 0343](../../../decisions/0343_solve_partial_function_telescopes.md)
for the conversion rule and case coverage.
