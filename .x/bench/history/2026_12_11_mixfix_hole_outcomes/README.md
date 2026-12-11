# Remembered expression outcomes in mixfix resolution

Compare `3911207` with the same checkout after
[`Mixfix.resolve_plain`](../../../../lib/mixfix/mixfix.ml) remembers the
outcome of each expression it parses within a pass. Both use the pinned
OxCaml `5.4.0-ox9` development build of `agda-oxcide/bin/agx.exe` on an
Apple M5 Pro with macOS 26.4.1. The standard library is pinned at
`2a5a0dec0a3cb5c87468ce101388a513d39dbf10`.

## Where the steps went

Instrumenting the resolver at `3911207` while checking
`Data/Nat/Properties.agda` counted 323,851 resolver steps for 18,614
tokens in 3,993 operator sequences. One sequence, the reasoning chain at
line 336 of `Algebra/Lattice/Properties/BooleanAlgebra.agda`, spent
235,003 of them; three more chains in that module spent 3,214 to 39,217.
Both `_≈⟨_⟩_` and `_≈⟨_⟨_` begin with `≈⟨`. A step closed by `⟨` is first
read up to an awaited `⟩`; there, `⟨` also opens `_⟨_⟩_` over the rest of
the chain, and every later step repeats the same nested attempts.

The synthetic chain below alternates one `⟩` step with two `⟨` steps, each
hole containing `p $ q`, with `begin_`, `_∎`, `_⟨_⟩_`, and `_$_` in scope.
The table gives the smallest step budget that resolves it. Before the
change, 16 steps exceed the default budget of one million.

| Reasoning steps | Tokens | Steps before | Steps after |
| ---: | ---: | ---: | ---: |
| 2 | 15 | 47 | 45 |
| 4 | 27 | 412 | 121 |
| 8 | 51 | 30,987 | 438 |
| 16 | 99 | > 2,000,000 | 1,545 |

[All lengths](steps.csv)

## Checker results

Each observation runs `agx check --jobs 1 --diagnostics compact --color
never --include <stdlib/src>` in a fresh process. Pairs alternate build
order, and every pair produced identical stdout, diagnostics, and exit
status. macOS `/usr/bin/time -lp` supplies user CPU time, retired
instructions, and maximum RSS. The host load average was above 50, so
retired instructions are the primary metric; wall time is in the samples.

| Workload | Pairs | Instructions M, before / after | User CPU s, before / after | RSS MiB, before / after |
| --- | ---: | ---: | ---: | ---: |
| `Data/Nat/Properties.agda` | 8 | 3,967.7 / 3,766.8 | 0.510 / 0.490 | 94.6 / 94.9 |
| `Data/Nat/Properties`, `Function/Bundles`, `Algebra/Bundles` | 6 | 5,294.1 / 5,112.2 | 0.710 / 0.710 | 111.0 / 110.5 |
| `Algebra/Lattice/Properties/BooleanAlgebra.agda` | 8 | 2,416.0 / 2,202.5 | 0.310 / 0.295 | 58.4 / 58.1 |

The table reports medians. Retired instructions fell by 5.1%, 3.4%, and
8.8%, and no sample ranges overlap. Peak RSS is unchanged within noise.

Before timing, both builds checked each of the 1,187 standard-library
modules as a root in a fresh process with a 120-second limit. Output and
exit status were identical for every module: 722 accepted and 465 rejected.

[Samples](samples.csv) · [Decision](../../../decisions/0376_remember_operator_expression_outcomes.md)
