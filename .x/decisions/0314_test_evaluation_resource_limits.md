# Test evaluation at resource and integer limits

Check zero-sized kernel budgets and exact charges. A charge that
exceeds the budget consumes the remaining fuel. Natural arithmetic
can produce the largest representable value and reports literal
exhaustion on overflow.

Require a step to resume either kind of blocked value and a depth
frame for a strict primitive. Check the exact allowance for converting
between strings and lists. For append and equality, exercise both
shared suffixes and copied bytes. At the midpoint, a string tail uses
its own backing buffer. Check signed integer rendering at the machine
limits, including resumption after the magnitude is solved.

The focused replays detect 24 variants in evaluation and 20 in term
operations that passed the previous suites. Four evaluator variants
timed out in both replays. `./x check` passed 1,119 native tests and
109 specifications.

Both full runs used `./x mutate agda-oxcide/semantics/core`
with the default timeout and colocated tests.

| Revision | Mutants | Killed | Timed out | Survived |
| --- | ---: | ---: | ---: | ---: |
| `a94afda` | 1,392 | 1,058 | 15 | 319 |
| Evaluation limit cases | 1,392 | 1,089 | 15 | 288 |

The survivor list shrank by 24 variants in `eval.ml` and seven in
`term.ml`.
