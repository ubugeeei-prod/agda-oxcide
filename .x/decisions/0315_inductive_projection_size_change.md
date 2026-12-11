# Inductive projections in size-change analysis

The Kleene list maps recurse through two different shapes. The nonempty
record's tail projection preserves a non-increasing edge. Matching the
constructor of the possibly empty datatype supplies the strict edge in the
cycle. The checker now keeps a relevant canonical record projection on a bare
variable. Prefix calls qualify when they supply exactly the record parameters
and receiver. Retaining the projection elimination preserves the receiver's
identity when a later match refines a different slot.

An eta-record constructor contributes zero to descent. Its field can still
provide strict evidence through a proper subterm. A pair of mutually
recursive record wrappers exposed why this matters. The first prototype
accepted their cycle through a constructor pattern and a projection. The
completed change rejects it because the two edges only preserve size.
Agda 2.8 also rejects that fixture at the non-eta pattern boundary. The Agda
termination implementation treats eta constructor wrapping as size neutral
and strips inductive projections during argument comparison. [Pinned Agda termination source](https://github.com/agda/agda/blob/3d04bacca842729f9c0869b9287256321b5f450f/src/full/Agda/Termination/TermCheck.hs#L1236)

Agx checks `Data.List.Kleene.Base` at stdlib v2.4 after previously rejecting
`map+` at line 130. `Data.List.Kleene` also checks. Its sibling
`Data.List.Kleene.AsList` now reaches the constructor-pattern error at
54:20. Agda 2.8.0 checks the exact shared fixture in an isolated copy and
rejects the independent projection-and-reconstruction loop with a termination
diagnostic. The colocated safe specification checks a count that follows the
same two edges and computes to two. The native cases cover the copattern
map, dotted projection, and rejected cycles.

## Measurement

Both executables used a release build with pinned OxCaml 5.4.0+ox from
`9c02d65`, changing only the termination implementation. Fifteen
alternating pairs per accepted control were measured on an Apple M5 Pro
with one check job, including process startup. Checks returned byte-identical
output on both builds.

| Control | Before median ms | After median ms | Median paired change |
| --- | ---: | ---: | ---: |
| `Data.List.Base` | 34.092 | 34.297 | +1.89% |
| `Data.Nat.Base` | 23.601 | 24.599 | +2.66% |

This run records a small slowdown on the accepted controls. The newly
accepted Kleene input has different outcomes across builds.
[Raw paired timings](../bench/history/2026_12_11_inductive_projection/accepted_checks.csv)
