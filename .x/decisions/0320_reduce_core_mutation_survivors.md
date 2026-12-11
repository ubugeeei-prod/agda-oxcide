# Reduce the remaining core mutation survivors

The colocated suite at `9c02d65` left 288 of 1,392 variants alive.
Adding the existing elaboration, checker, semantic dump, and builtin
library tests reduced that baseline to 257 survivors. Both baseline
runs reported 15 timeouts.

For the caller suite run, prepare the checker test's fixture
dependencies after the mutation mirror is created. The runner builds
the executables directly, so Dune's test action dependencies are
absent from the build tree.

```sh
opam exec --switch=. -- dune build --root _build_mut/src --profile release \
  .x/fixtures/owned/identity.agda .x/fixtures/owned/nat.agda \
  .x/fixtures/owned/recursive_nat.agda .x/fixtures/owned/sort_shadow.agda \
  .x/fixtures/owned/wrong_type.agda
./x mutate agda-oxcide/semantics/core agda-oxcide/semantics/elab \
  agda-oxcide/semantics/check agda-oxcide/semantics/dump \
  agda-oxcide/semantics/library
```

Make universe quotation build the maximum in one pass. When equal
visible lengths share a backing string, those lengths already identify
the same starting offset. Use that fact in literal equality and
ordering. Represent printer precedence as an ordered variant and a
candidate kept argument position as an optional integer.

Extend tests for nested case-tree slots, concrete projections, both
blockers in an equation, constructor saturation, kept parameters,
shifted universe levels, and resource budgets. Check that a literal
case at the far end of a 256-entry table fits the binary-search
step bound.

## Mutation results

| Core mutation run | Sites | Killed | Timed out | Survived |
| --- | ---: | ---: | ---: | ---: |
| `9c02d65`, colocated tests | 1,392 | 1,089 | 15 | 288 |
| `9c02d65`, with caller suites | 1,392 | 1,120 | 15 | 257 |
| First pass, colocated tests | 1,363 | 1,118 | 13 | 232 |
| Colocated tests before the last four cases, two-second limit | 1,363 | 1,129 | 15 | 219 |
| Final colocated tests, including replay | 1,363 | 1,132 | 15 | 216 |
| Final tests and caller suites, including replay | 1,363 | 1,145 | 15 | 203 |
| Final tests, caller suites, and other entrypoints, including replay | 1,363 | 1,148 | 15 | 200 |

The first four rows enumerate every site. The replay ran each of the
232 first-pass survivors by its mutation ID with a two-second limit per
invocation. The late evaluator and unifier tests caught 16, three of
which were detected by the last four cases. Before those four cases,
the replay and the full two-second run agreed on all 219 survivors.
The existing elaborator, checker, dump, and library suites caught 14,
with one detection shared with the late tests.
The remaining checks caught five, including two shared with the late
tests. These checks exercised CLI, LSP, native lowering, the 110 Agda
specifications, five owned inputs, and three standard-library modules.
CLI comparisons used exit status, stdout, and stderr. No replays timed out.
The last three rows preserve the timeout classifications from the full
two-second run. The revised core generated 29 fewer sites, with zero exclusions.

The survivors include optimization choices and guards whose conditions
overlap for valid inputs. For example, a UTF-8 slice starts at a scalar
boundary, so the backwards search can never move left from the slice's
start when the current byte is a valid leading byte. The dense renaming
thresholds also affect which representation performs the same inverse.
The campaign leaves their observable results as the test contract.
The 200 remaining sites comprise 113 in unification, 39 in evaluation,
24 in renaming, and 24 in term storage and comparison.

`./x check` passed 1,155 native tests and 110 Agda specifications after
integration with `06b2302`.

## Performance

The revised release evaluator allocates 120 fewer heap bytes per
quotation in the three-atom probe. The release CLI agrees on the
output from three standard-library modules. The paired wall-time
interval includes zero.
[Benchmark results](../bench/history/2026_12_11_level_quotation/README.md)
