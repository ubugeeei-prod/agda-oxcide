# Lowered code computes the evaluator's value

`agx run` lowers a checked Bool or Nat `main` to Cranelift and executes it.
`lower_bool.agda` and `lower_nat.agda` prove the value encodings and that an
accepted natural fits its bound, but neither models the code the lowerings
emit. This record proves for a model of that code that it returns the
evaluator's value, and adds an enumerated differential test.

## What is proved

[`lower.agda`](../../agda-oxcide/native/lower.agda) models the emitted code
(`Code`): I64 constants, additions, subtractions, and multiplications
naming earlier values by definition order, `out` for a return or the jump
carrying a branch's result, and `diamond` for a conditional branch to two
blocks that jump to a join with one parameter. The join sees only the
values defined before the branch and its parameter, Cranelift's dominance
rule. `Machine top` executes the code over a word of `suc top` values:
addition and multiplication wrap, and subtraction is two's complement.

- `natural-lowered`: `emit` follows `Lower_nat`: a successor is an addition
  of one, and a subtraction is emitted only when the left magnitude is at
  least the right one, and a zero constant otherwise. When every sum and
  product it emits is at most a bound below the word size (`Accepted`, the
  checker's `checked_add` and `checked_mul` guards), the code returns the
  evaluator's value.
- `boolean-lowered`: `lower-bool` follows `Lower_bool`: each selector
  operand is lowered and bound as the next input, a constant is the word 0
  or 1, and a split on an input branches on its word. The code returns the
  value `decide` gives the inlined term.
- `emit-correct` and `bool-correct` carry the invariant: running the code
  reaches the continuation in an extended environment holding the value.
  `Sim` relates each source input to its SSA level.
- The four-bit examples show the bound is needed (9 + 9 wraps to 2) and
  that truncated subtraction returns zero.

## What is tested

`lower_test.ml` ("lower enumeration") checks one module containing 10,081
natural programs and 3,250 Boolean programs. The naturals are every term of
depth one and every binary term of depth two over `zero`, `1`, `2`, `5`,
`suc`, `+`, `-`, and `*`, and aliases that add one to every seventeenth
earlier definition. The Booleans apply all four unary truth tables, all 16
binary truth tables defined by full splits, and 16 selectors that split
their first argument and return the second, its negation, or a constant, to
constants and unary applications. Each program `p` has the witness
`p ≡ value` by `refl` for a value the test computes, so the checker's
evaluator agrees with the reference before lowering. Every program is then
lowered, executed, and compared with the same value. `agx_test.ml` runs 72
random programs of depth up to three through `agx run` the same way. All
agreed; no divergence was found. A mutated reference (5 evaluating to 6)
fails at the first witness.

## Scope

The proof is a specification proof about a model of the emitted code. It
omits the checked HIR and the inlining of definitions, the visit and
command-word budgets, constructor-layout checks, block ordering, and the
calling convention, and assumes Cranelift and the I64 ABI implement the
machine. It is not a refinement proof of `Lower_nat`, `Lower_bool`, or
Cranelift. The tests are executable conformance evidence on the enumerated
and sampled programs.
