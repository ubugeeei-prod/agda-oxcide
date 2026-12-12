# Abstract dependent rewrite proofs

The self-check of `ConstructorReadback.cycle` in `eval.agda` failed on
`4ea3a26e`. Rewriting by `p : lhs ≡ rhs` changed the type of the original
`p` to `rhs ≡ rhs`. That both prevented passing the original witness to a
recursive call and allowed returning it as a proof of a different equation.
Agda 2.8.0 accepts the recursive call and rejects the latter use.

Include the normalized proof in the dependency closure before splitting
the telescope. The parent variables needed to form the proof retain their
original types. In the goal and subsequent binder types, abstract occurrences
of the proof into the generated equation slot before abstracting the left
endpoint. Matching the slot against refl then transports both indices in
`Check n p`. The right endpoint and reflexive rewrite handling from
[decision 0495](0495_rewrite_right_endpoints.md) stay unchanged.

The auxiliary tests cover dependent results, a later parameter, reuse by
name, reduction, and a wrong acceptance under `--without-K`. Agda 2.8.0
and the new checker agree on these examples. The elaboration suite, lint,
and self-check pass locally. These are executable checks, with no claim of
a general refinement proof for with-abstraction.
