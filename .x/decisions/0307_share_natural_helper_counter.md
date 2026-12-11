# Share the counter boundary in natural arithmetic helpers

Division and modulo switch formulas when `n` passes `j`. Compute that
boundary once and share the remaining count and the literal result
construction. Keep operand forcing, the checked divisor construction,
and the checked additions in evaluation order. The optional fast-path
result retains its `value or_null` layout.

Add evaluator cases for saturating subtraction, multiplication, Boolean
comparison and its fallback, and both sides of the counter boundary. The
cases compare quoted results and require `Resource_exhausted Literal` on
overflow. The original instrumented evaluator passed all 24 variants in
`builtin_nat` with the earlier tests. With the added cases, 19 of those
variants failed and ordinary evaluation passed. Four survivors change the
registration threshold from zero to one, which is below every valid Boolean
constructor ID. The division-only `n > j` to `n >= j` variant also survives
because the additional quotient at equality is zero. Modulo exposes that
same boundary change after the branch is shared.

Replaying the 21 variants generated in the refactored `builtin_nat` with
the evaluator tests killed 17. The four registration-threshold variants
were the remaining survivors.

`./x mutate agda-oxcide/semantics/core` used the default timeout and the
colocated tests in both runs.

| Revision | Mutants | Killed | Timed out | Survived |
| --- | ---: | ---: | ---: | ---: |
| `abc7497` | 1,395 | 646 | 10 | 739 |
| Shared counter | 1,392 | 669 | 10 | 713 |

The new cases also detect six previously surviving variants in Boolean
registration and checked multiplication. `./x check` passed 1,064 native
tests and 109 specifications.

[Release checker measurements](../bench/history/2026_12_11_natural_helpers/README.md)
