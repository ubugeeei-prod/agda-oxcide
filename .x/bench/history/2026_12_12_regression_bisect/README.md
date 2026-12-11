# Instruction regressions after `6424393`, by commit and by feature

Between `6424393` and `5b399d9`, standard-library checks gained 0.5% to 2.0%
instructions, even with the third performance round's own savings included.
This record attributes the gain to commits, and measures the cost of
features that landed earlier on 2026-12-11 by comparing each feature commit
with its parent.

## Method

Each build is a release build of `agda-oxcide/bin/agx.exe`. For a commit,
`agda-oxcide/` and `lib/` come from `git archive` at that commit, and the rest
of the tree from `5b399d9`. The builds ran on a dedicated Blacksmith testbox
(`blacksmith-32vcpu-ubuntu-2404`) with the pinned OxCaml `5.4.0-ox9`.
Instruction counts come from Valgrind 3.26.0 `cachegrind --cache-sim=no`, one
run per build and workload, because the count is deterministic for a binary.
Each run is `agx check --jobs 1 --diagnostics compact --color never` with the
standard-library include. The workloads are `Data/Nat/Properties` (nat),
`Data/List/Properties` (list),
`Algebra/Lattice/Properties/BooleanAlgebra` (boolean), and `Data/Nat/Properties`,
`Function/Bundles`, `Algebra/Bundles` checked together (three).

Every build gave the same stdout, diagnostics, and exit status on every
workload. Three intermediate commits, `8d83955`, `b8f1bd7`, and `46ef130`, do
not compile on their own and are absent from the table.

## Commits since `6424393`

Changes are cumulative and relative to `6424393`. Only the commits where some
workload moved by more than 0.15 points are listed. [All commits](commits.csv)

| Commit | nat | list | boolean | three | Cause |
| --- | ---: | ---: | ---: | ---: | --- |
| `c61f90a` warnings | +0.27% | +1.16% | +0.59% | +0.57% | warning collection, plus a shift in major-heap marking |
| `988d052` instance fields | +0.56% | +1.32% | +0.58% | +0.77% | major-heap marking only |
| `c70e0b2` opaque copies | +1.38% | +1.92% | +1.91% | +1.59% | a hash-table write for every module-application copy |
| `c70dad1` pattern lambdas | +1.44% | +1.93% | +2.25% | +1.62% | boolean only |
| `5cd4922` batch space overhead | +1.45% | +1.97% | +2.28% | +2.35% | intended: lower peak memory in batches |
| `c060c32` curried last binder | +0.76% | +1.63% | +1.04% | +1.81% | performance round three |
| `c058cf0` cubical | +1.11% | +1.72% | +1.10% | +2.12% | major-heap marking only |
| `b8349d4` universe polymorphism | +1.23% | +1.92% | +2.10% | +2.24% | an option read for each fresh level |
| `7dd7d30` universe sorts | +1.52% | +2.17% | +2.26% | +2.52% | numeric suffix scan of each declared name |
| `1b65699` option flags | +0.76% | +1.46% | +1.52% | +1.64% | performance round three |
| `81a1f5d` stuck calls | +0.81% | +1.87% | +1.52% | +1.67% | list only |
| `82a3293` imported warnings | +0.49% | +2.00% | +1.81% | +1.59% | |

Cachegrind function diffs between neighbouring builds explain the
attributions:

- `c70e0b2` adds 19.5 M instructions on nat. They are in
  `Hashtbl.insert_all_buckets`, `Interface.replace`, `caml_modify`, and minor-GC
  promotion of the buckets of `applied_copies`. This is the only large code
  cost in the range.
- `c058cf0` and `988d052` add 7 M to 8 M instructions on nat, almost all in
  `do_some_marking`. The major GC marks a different share of the heap at
  exit when the allocation total shifts. That is not checker work, and the
  same effect moves other commits by up to 0.35 points in either direction.
  The cubical interval check costs no measurable instructions on this path.
- `c61f90a` spends about 3 M instructions on list in
  `Declaration_warnings.expression` and `List.concat_map`. The rest of its
  1.16% is marking.
- `b8349d4` reads `--universe-polymorphism` for every fresh universe level,
  and every option read then copied the option table (below).
- `7dd7d30` spends 2 M instructions in `Session.suffixed_sort` and
  `suffix_digit`, which check each new name for a universe suffix.

The reflection lane's `d00c098` (name literals in the evaluator) changes no
workload by more than 0.02%.

## Feature commits before `6424393`

Each row compares a feature commit with its parent. [Samples](features.csv)

| Feature | Commit / parent | nat | list | boolean | three |
| --- | --- | ---: | ---: | ---: | ---: |
| Options checked per pragma | `c958f2e` / `162cd8a` | +2.08% | +1.75% | +4.44% | +3.50% |
| Instance postponement | `0418b73` / `3ea55ee` | +0.17% | +0.02% | −0.01% | +0.20% |
| Abstract and opaque blocks | `a731465` / `f9e7791` | +0.12% | +0.30% | +0.07% | +0.03% |
| Coinduction and guardedness | `7264a04` / `da7bd9c` | +0.29% | +0.40% | +1.30% | +0.39% |
| Musical coinduction | `36f1967` / `a09666e` | +0.03% | +0.03% | +0.02% | +0.03% |
| Builtin validation | `232d1c3` / `ed83d62` | +0.33% | −0.44% | +0.25% | +0.32% |
| Builtins bound once | `f409146` / `cc925ef` | 0.00% | 0.00% | 0.00% | 0.00% |
| Cubical kernel | `3bb294e` / `1122b99` | +0.24% | +0.37% | +0.17% | +0.26% |
| Sized types | `2411a31` / `05eacf6` | +7.42% | +9.30% | +9.15% | +11.49% |
| Sized types, follow-up | `0e1bd6a` / `2411a31` | −0.01% | 0.00% | 0.00% | 0.00% |

The pragma option checks and sized types share one cause. `Options.raw`
looked up the default of a flag with `List.find` over `switches @ specials`,
which copied the 61-entry switch table on every read. Before the lookup it
scanned the assigned flags, so the copy was wasted whenever the flag was
set. Sized types read `--sized-types` before each unification. On nat at
`2411a31`, the copies account for 100 M instructions in `@` and 40 M in
`caml_initialize`. The
[option default comparison](../2026_12_12_option_defaults/README.md) removes
them, and the [module-application copy table comparison](../2026_12_12_applied_copy_table/README.md)
removes the module-application copy table.
