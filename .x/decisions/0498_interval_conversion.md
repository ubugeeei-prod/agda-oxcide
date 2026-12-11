# Interval conversion decides equality in the free De Morgan algebra

[Decision 0496](0496_cubical_interval_kernel.md) adds the cubical interval
to the kernel. `Unify.unify_interval` follows upstream's
`compareInterval`. `interval_form` turns each side into a disjunction of
conjunctions of literals, each an atom with a polarity: negation moves
inwards, ∧ distributes over ∨, and ∨ concatenates. `interval_below l r`
holds when every clause of l contains all the literals of some clause of
r, and two sides are equal when each is below the other. The cubical lane
asked for a proof that this is exactly equality in the free De Morgan
algebra on the atoms.

Module `IntervalConversion` of
[`unify.agda`](../../agda-oxcide/semantics/core/unify.agda) reads an
expression in the four-element De Morgan algebra `M`: 0 < a, b < 1, with a
and b incomparable and ~a = a, ~b = b. Laws of `M` are checked by
evaluation over all of its elements (`law1` to `law3`). M generates the
variety of De Morgan algebras (Kalman, 1958). So two expressions are equal
in the free De Morgan algebra exactly when they agree under every
valuation in M. This record cites that fact and does not prove it. The
module proves:

- `form-sound`: a normal form has the value of its expression, for both
  polarities.
- `below-sound` and `convertible-sound`: when `below` holds both ways, the
  two expressions agree under every valuation.
- `below-complete` and `convertible-complete`: the converse. If `below l r`
  fails, some clause c of l contains no clause of r. The valuation
  `split c` sends an atom to a when both of its literals are in c, to b
  when neither is, and otherwise to the endpoint that makes the present
  literal true. Under the lattice map `h : M → Bool` with h a = h 1 = true,
  every literal of c is true and every literal outside c is false. So l is
  true and r is false.
- Evaluated: `i ∨ ~ i` is not convertible with `i1`, nor `i ∧ ~ i` with
  `i0`, and the valuation i = a shows why. De Morgan, distributivity, and
  absorption are conversions.

Atoms are numbered and compared by number, where `unify.ml` compares them
by conversion. The model omits metavariables, postponement, the step
budget, and which mismatches `unify.ml` reports as final. This is a
specification proof about the algorithm, not a refinement proof of
`unify.ml`.
