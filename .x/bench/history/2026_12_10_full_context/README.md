# Full-context metavariable solutions

Compare `before.csv` and `after.csv` with the environment and source hashes in
`environment.json`. Both use prebuilt native release code, 128 operations per
batch, three warmup batches, and eleven measured batches on the same shared
Apple Silicon host. The baseline is the unmodified algorithm at `bf32350`.

| Workload | Before, median | After, median | Ratio | Heap bytes before → after |
| --- | ---: | ---: | ---: | ---: |
| Solve, 8 variables | 364 ns | 286 ns | 1.27× | 2,465 → 1,817 |
| Solve, 32 variables | 2,200 ns | 725 ns | 3.03× | 6,113 → 3,353 |
| Solve, 128 variables | 38,000 ns | 3,442 ns | 11.04× | 20,705 → 9,497 |
| Solve, 512 variables | 501,099 ns | 14,941 ns | 33.54× | 79,073 → 34,073 |
| Source implicit argument, 32 variables | 49,284 ns | 46,340 ns | 1.06× | 233,905 → 231,057 |
| Complete 128-definition source check | 684,201 ns | 696,799 ns | 0.98× | 2,450,521 → 2,450,521 |

The large improvement belongs to identity substitutions in the solver, whose
previous position searches were quadratic. The ordinary source workload has
mostly small contexts and shows no established whole-check improvement. Small
timing differences on this shared host need repeated runs before attributing a
regression or improvement. All stages, including slower rows, remain in the raw
data. No comparison against upstream Agda is made here.

Each solver operation validates the entire installed lambda body against the
expected scoped term. The source workload checks a real implicit argument.
The general renaming path remains the differential reference. The colocated
safe specification proves exact recognition of the full-context shape; native
implementation refinement remains an open proof obligation.
