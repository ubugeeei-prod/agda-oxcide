# Let later patterns settle stuck constructor splits

`Data.List.Relation.Unary.All.Properties.tabulate⁻` takes an
`All P (tabulate f)` and a `Fin n`. The first argument's constructors
cannot be compared with `tabulate f` while `n` is unknown. Matching either
constructor of `Fin n` refines `n` to a successor, so `tabulate f` reduces
to a cons and the check can proceed.

When every active split in the first row is undecided, introduce another
written argument if the remaining type is a function. Use normal
argument introduction and retry the splits in the extended context.
This was already allowed for absurd patterns. All constructors still
need a decided outcome before compiling their branches, and coverage
still rejects an omitted inhabited branch.

The clause test checks reduction through both `Fin` constructors and
rejects the version missing the successor case. Pinned Agda 2.8.0
agrees on both cases and accepts the reduced `tabulate⁻` example.

The pinned standard-library run at `515e769a` and with this change
completed all 1,187 checks. Both binaries accepted the same 805 files
with identical success output. Only the first diagnostic of the 31
files blocked by `tabulate⁻` changed. Each reached the remaining
`takeWhile⁻` rewrite error at
`Data/List/Relation/Unary/All/Properties.agda:759:36`.

The native CLI control checked 120 definitions from the pinned
`Data/List/Base.agda` with both development binaries. On Darwin arm64
with OxCaml 5.4.0+ox, 21 alternating pairs after three warmup pairs had
median elapsed times of 26.8 ms before and 26.6 ms after. The median
paired ratio was 0.991 and the observed ranges overlap.
[Raw wall times](../bench/history/2026_12_11_later_pattern_splits/list_base_times.csv)
