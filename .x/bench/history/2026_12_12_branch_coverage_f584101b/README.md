# Coverage and compatibility at f584101b

The Darwin arm64 instrumented test run covered 114 implementations
with zero skipped points. The [CI run](https://github.com/ubugeeei-prod/agda-oxide/actions/runs/48968756014)
reported 4,296 named cases and 138 modules with tests and safe Agda
specifications. The arm64 report's source hashes matched the instrumented
checkout before dashboard generation. Native refinement remains open.

| Revision | Lines reached | Branch outcomes reached |
| --- | ---: | ---: |
| [d2439b88](../2026_12_12_branch_coverage_d2439b88/README.md) | 35,181 / 36,464 (96.48%) | 17,584 / 19,315 (91.04%) |
| [f584101bab5e800806914a93c413d1c40cb048ad](coverage.json) | 35,510 / 36,811 (96.47%) | 17,829 / 19,588 (91.02%) |

Tests reached 329 more lines and 245 more branch outcomes. The code
grew by 347 lines and 273 outcomes, leaving 18 more missed lines and
28 more missed outcomes.

## Mutation testing

```
./x mutate lib/nat128/nat128.ml lib/nat128/nat128_test.ml
./x mutate agda-oxide/semantics/elab/indices.ml agda-oxide/semantics/elab/indices_test.ml
```

| Test suite | Detected | Survived | Excluded | Timed out |
| --- | ---: | ---: | ---: | ---: |
| [Nat128 at f584101b](nat128_mutations.txt) | 161 / 166 | 5 | 0 | 0 |
| [Index splitting at e25c8958](index_before.txt) | 173 / 261 | 88 | 0 | 0 |
| [Index splitting at f584101b](index_mutations.txt) | 177 / 261 | 84 | 0 | 0 |

The [symbolic domain check](../../../decisions/0782_symbolic_index_domains.md)
changed the population from 248 index mutations to 261. The last two
runs above use the same implementation and sites. A new test requires
a solved prefix to determine the type of a later constructor clash
across a blocked equation. It detected four additional changes to the
initial counts and the increment of the solved prefix.

The separate [size-change experiment](../../../decisions/0774_size_change_boundaries.md)
detected 310 of 334 changes after extending the tests, up from 301.
Both runs timed out on five mutants. Those remain separate from detections.

## agda2hs

The [eight-worker run](agda2hs/results.json) at `f584101b` used a
30-second deadline per file. All [103 checks](agda2hs/agda2hs.json)
completed, with 46 acceptances and 57 rejections. All 20 modules accepted
at [d2439b88](../2026_12_12_branch_coverage_d2439b88/README.md#agda2hs)
still pass. The 26 additions include Haskell.Prim.Double, List, Monoid,
Applicative and Enum.

| First diagnostic in Haskell | Affected modules |
| --- | ---: |
| Prim.Traversable, line 68 | 30 |
| Law.List, line 54 | 14 |
| Law.Semigroup.Def, line 16 | 6 |
| Law.Num.Def, line 69 | 5 |
| Prim.Strict, line 6 | 1 |
| Law.Num.Word, line 1 | 1 |

These counts group the first failure in a module or one of its imports.
The [five-package report](../2026_12_12_fixture_compatibility_5035c396/README.md)
continues to use a single revision for all packages.
