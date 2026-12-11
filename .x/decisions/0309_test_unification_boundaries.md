# Test unification and postponed constraints

The run at `f432315` left 315 variants in `unify.ml`. Add kernel tests
through conversion, equation solving, probing, retrying, and recovery.
Check both orientations of natural constructor and literal equality,
recover a constant family over a checked constructor while respecting
kept and frozen metavariables, and verify that postponed equations
either resume or return the original mismatch and origin.

Compare open levels with integer evaluations of thirteen expressions
over two variables. Zero inputs expose the constant floor. Setting each
variable high in turn exposes its presence and successor offset. Check
quotation, conversion, and universe ordering against these evaluations.
Also cover successor subtraction, maxima that solve to zero, and
strengthening independent and dependent codomain levels. Upstream Agda
2.8.0 and `agx` both accepted five source-level examples of level
arithmetic and codomain sorts.
[Agda universe level operations](https://agda.readthedocs.io/en/latest/language/universe-levels.html#level-arithmetic)

Force metavariable exhaustion after a probe has assigned its domain and
verify rollback through the next equation. Bound the separate recovery
test with a step allowance. Two mutations to retry's progress check
requeue the same equation until that allowance is exhausted.

Of the 579 variants in the targeted replay of `unify.ml`, 67 previously
passing variants failed with the new tests. The two retry variants
initially timed out and also failed when replayed with the step allowance.

Both full runs used `./x mutate agda-oxcide/semantics/core` with
the default timeout and colocated tests.

| Revision | Mutants | Killed | Timed out | Survived |
| --- | ---: | ---: | ---: | ---: |
| `f432315` | 1,392 | 793 | 13 | 586 |
| Unification boundary cases | 1,392 | 866 | 13 | 513 |

The survivor list shrank by 69 variants in `unify.ml` and four in
`eval.ml`. `./x check` passed 1,081 native tests and 109 specifications.
