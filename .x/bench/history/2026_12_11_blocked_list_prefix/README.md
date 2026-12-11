# Suffix inference under a blocked list prefix

Compare `acc4fcb6648f0d63170a7d0aa6ca6b32cf486f7a` with
`1a3f350ecb298ea4b6ca25b39229e293530ea8e8`. Both release executables use
OxCaml 5.4.0-ox9 and Dune 3.22.2. The host, standard library revision, and
accepted control protocol match the
[sequential let replay](../2026_12_11_sequential_let_shadowing/README.md).

| Executable | SHA-256 |
| --- | --- |
| Baseline | `aca72e294c5a4573aa8a0b927a35a3bae2f8a747b6ef5ce9e6b16e349698c8f7` |
| Candidate | `b6e848711582266b7903b3179759d0b529627d8c9aa3238e1cbbf12cbce429b8` |

The affected replay covers the 54 roots stopping at
`Data.List.Membership.Setoid.Properties:235:17` after the
[reciprocal universe bounds change](../2026_12_11_reciprocal_universe_bounds/README.md).
All 54 move to the dependent `Any` type comparison at 248:15. Each lane has
54 rejections, zero accepted roots, and zero incomplete checks. The replay
uses four workers, a 30-second deadline per check, and a 1 MiB limit per
output stream.

The separate eleven-root replay retains two accepted roots and two other
first diagnostics. Its seven roots with the suffix blocker reach the same
dependent `Any` comparison.

All three accepted controls produce identical output and exit codes. The
host ran other workloads during collection, yielding inconsistent changes
in elapsed time across the controls. Median retired instructions increase
by 0.39% to 0.64% in this run.

| Module | Median elapsed ms, before / after | Median instructions change | Median cycles change | Median peak RSS change |
| --- | ---: | ---: | ---: | ---: |
| `Data.Nat.Base` | 61.12 / 80.45 | +0.58% | +5.87% | +0.41% |
| `Function.Bundles` | 119.06 / 116.99 | +0.64% | +2.45% | −0.59% |
| `Algebra.Bundles` | 149.74 / 147.45 | +0.39% | +0.57% | +0.05% |

[Control samples](samples.csv) · [Direct replay](direct_replay.csv) ·
[Affected replay](affected_replay.csv)

See [decision 0335](../../../decisions/0335_recover_suffix_under_a_blocked_prefix.md)
for the induction rule and behavioral checks.
