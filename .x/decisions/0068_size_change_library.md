# 0068: Size-change termination in `lib/size_change`

## Decision

Termination checking is split in two. `lib/size_change` (`agx-size-change`)
owns comparisons, call matrices, composition, the closure of a call graph, and
the criterion. `agda-oxcide/semantics/elab/termination` only extracts a matrix
for every recursive call in a case tree.

Call arguments are compared by shape. Variables and constructor applications
are kept, solved metavariables are looked through, and every other term is
opaque. Nothing is reduced.

## Rationale

The analysis is independent of Agda: it needs integers for functions and a
comparison per argument and parameter. Language-independent libraries belong
under `lib/` (owner request, 2026-12-10).

The first extraction evaluated call arguments, so `f (pred (suc n))` counted
as a call on `n`. That is sound, but upstream Agda 2.8.0 rejects it, and a
source accepted here should be accepted there. Comparing by shape matches
upstream on the cases tried: `f (pred (suc n))` and `g (0 + n)` are rejected,
arguments solved by unification are accepted.

Matrices are immutable strings so the closure can deduplicate them by
structural equality without following pointers. The closure is bounded because
it can grow exponentially in the arity.

## Evidence

Seven named cases in `lib/size_change` cover the algebra, composition,
idempotence, lexicographic and permuted descent, the edge bound, and that the
scalar operations do not allocate. Six named cases in `termination_test.ml`
cover structural, lexicographic, and mutual recursion, recursion through
`with` and `where`, and the two rejected computed arguments. `size_change.agda`
proves the monoid, semilattice, and distributivity laws and that a decreasing
idempotent call stays decreasing under iteration. All sixty specifications in
the repository still pass the stricter checker.

## Open questions

- A projection of a variable is opaque. Upstream treats a field of an
  inductive record as smaller than the record.
- A field of an eta record matched on a neutral value is only known to be not
  larger than the record, so recursion on it is rejected.
- Forced patterns are not compared, so a call that only decreases a forced
  argument is rejected.
