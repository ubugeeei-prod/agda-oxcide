# Coverage and compatibility at d2439b88

The Darwin arm64 instrumented test run covered 114 implementations with
zero skipped points. The [native arithmetic library](../../../../lib/nat128/nat128.ml)
reached all 102 instrumented lines and all 61 branch outcomes.

| Revision | Lines reached | Branch outcomes reached |
| --- | ---: | ---: |
| [5035c396](../2026_12_12_branch_coverage_5035c396/README.md) | 35,004 / 36,274 (96.50%) | 17,449 / 19,172 (91.01%) |
| [d2439b88eed8f774814cfff59a80c525723c48f6](coverage.json) | 35,181 / 36,464 (96.48%) | 17,584 / 19,315 (91.04%) |

The suite reached 177 more lines and 135 more branch outcomes. The code
also grew, leaving 13 more missed lines and 8 more missed outcomes.

[CI](https://github.com/ubugeeei-prod/agda-oxide/actions/runs/48965734380)
reported 4,173 named tests and 138 audited modules with tests and safe
specifications. The arm64 verification report's source hashes matched
the instrumented checkout before dashboard generation.

## Mutation testing

```
./x mutate lib/nat128/nat128.ml lib/nat128/nat128_test.ml
./x mutate agda-oxide/semantics/elab/indices.ml agda-oxide/semantics/elab/indices_test.ml
```

| Test suite | Detected | Survived | Excluded | Timed out |
| --- | ---: | ---: | ---: | ---: |
| [Nat128 at 0847d4dd](nat128_before.txt) | 156 / 166 | 10 | 0 | 0 |
| [Nat128 at d2439b88](nat128_mutations.txt) | 161 / 166 | 5 | 0 | 0 |
| [Index splitting at d2439b88](index_mutations.txt) | 169 / 248 | 79 | 0 | 0 |

Tests for invalid word halves, decimal powers of ten and a product whose
top byte would be discarded detected five more mutations on the same
arithmetic implementation. Keep all five remaining mutations in the count.
The first three concern leading zero bytes or bits shifted out of a machine
integer. The fourth changes an invalid digit from 16 to 17 when the maximum
radix is 16. The last computes zero by subtraction for equal operands.

Index splitting now uses shared literal operations. Its set of mutation
sites changed from 255 to 248, so the difference in detection counts
cannot be attributed to the tests alone.

## agda2hs

The [focused run](agda2hs/results.json) used eight workers with a 30-second
deadline per file. The [103 outcomes](agda2hs/agda2hs.json) match the
six-worker run at 0847d4dd byte for byte. The [previous full run](../2026_12_12_fixture_compatibility_5035c396/README.md)
accepted 17 modules, rejected 5 and stopped 81 at the natural literal limit.
All 17 previously accepted modules still pass. Haskell.Prim.Word,
Haskell.Prim.Int and Haskell.Law.Int now pass too. No check stopped early.

The 83 remaining rejections first reach floating-point syntax in Prim.Double
(53), instance search in Prim.List (28), erasure in Prim.Strict (1) or
the unsolved-goal option in Law.Num.Word (1). A single-fixture run leaves
the five-fixture aggregate unchanged.
