# Unused signature sorts

[Decision 0305](../../../decisions/0305_skip_unused_signature_sorts.md)
omits sort synthesis for the outer function types of definition
signatures. A natural number can determine the result universe in a
signature. The same dependent function type, used as a term at an
explicitly finite universe, is still rejected by the native source test.
Agda 2.8.0 checks the reduced positive source.

## Compatibility

Against `ac111b9`, 18 modules move from rejected to accepted. These
include `Data.Vec.N-ary` (64 definitions), `Data.Nat.Solver`,
`Algebra.Solver.Ring`, and `Function.Related.TypeIsomorphisms`.
The standard library accepts 687 of 1,187 modules. The five fixtures
accept 788 of 2,919 modules with zero incomplete checks and no losses.
The narrower implementation that preserves sort synthesis for already
determinate levels has the same outcomes across all 2,919 modules.

## Scaling

The workload has an enclosing module with `n` parameters of type
`Level`. A function takes `n` arguments with types `Set l₀` through
`Set lₙ₋₁` and returns `Nat`. Its single clause ignores the arguments and
returns `0`. To generate each size, emit one `(Xi : Set li)` group per
level in the signature and one `_` per argument in the clause. Both
builds check the same one-definition source at every sampled size.

The baseline already allows index-dependent signature levels. It still
computes the maximum of the known levels at each function argument.
The candidate skips this work because the signature's sort is unused.
Release builds use OxCaml 5.4.0-ox9 and Dune 3.22.2 on an Apple M2 Max
with macOS 26.6.2. Each order uses one warmup and three fresh-process
samples per lane.

| Arguments | Forward median ms, baseline / candidate | Reverse median ms, baseline / candidate |
| ---: | ---: | ---: |
| 128 | 7.17 / 5.75 | 7.25 / 5.89 |
| 2,048 | 514.74 / 189.27 | 515.63 / 190.25 |
| 4,096 | 2,242.05 / 776.11 | 2,236.73 / 779.30 |

At 4,096 arguments, checks are 2.87–2.89× faster. Retired instructions
fall from 14.70–14.71 billion to 1.38 billion. Median peak RSS falls from
35.11 MiB to 29.72 MiB in both orders.

[Scaling samples](scaling_samples.csv)
