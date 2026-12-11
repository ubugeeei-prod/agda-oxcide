# The level order is complete on normal forms

[Decision 0478](0478_level_order_simple_completeness.md) proved
`level_leq` complete on a constant or one shifted variable. Sorts such as
`Set (ℓ ⊔ 1)` and `Set (a ⊔ b)` were left out, so a datatype whose sort
mentions two variables, or a variable and a constant, had no completeness
guarantee.

Module `LevelNormalCompleteness` of
[`unify.agda`](../../agda-oxcide/semantics/core/unify.agda) proves the
model's `leq` complete on every level in normal form. A level is normal
when its variables are distinct and `make` leaves its constant in place,
that is, the constant is zero or above every offset. It proves:

- `atom-below`: if a ≤ b in every environment, each atom of a has an atom
  of b with the same variable and an offset at least as large. Otherwise
  the environment that sends that variable above every offset of b puts a
  above b.
- `merge-inv`: merging b's atoms into a's keeps the variables distinct
  and ends with exactly b's atoms, so `equal` sees the same size and finds
  every atom (`size-≤` both ways, `all-in-complete`).
- `constant-settles`: the merged constant settles to b's. A constant of a
  above b's constant is reached by an offset of b and dropped.
- `normal-complete`: with `leq-sound`, `leq a b` holds on normal levels
  exactly when a ≤ b in every environment.

Evaluated examples check `a ⊔ b ≤ b ⊔ a`, `a ⊔ 1 ≤ a ⊔ 2`, the refusal
of `a ⊔ 2 ≤ a ⊔ 1`, and `a ⊔ b ≤ suc a ⊔ b`.

Normality is an assumption about the levels that evaluation produces. The
section does not prove that `level_maximum` in `eval.ml` returns normal
levels. Without it the model's check is incomplete: an evaluated example
shows that a list with a duplicated atom is refused against its own
value. The model keeps the omissions of [0465](0465_level_order_soundness.md),
such as metavariables and blocked levels. This is a specification proof
about the model, not a proof about `unify.ml`.

While writing the proof, agx rejected two forms that pinned Agda 2.8.0
accepts. The proof avoids both:

- An absurd pattern for `pair zero b ≡ pair (suc n) b` without K. agx
  stops at the reflexive equation `b = b` before it sees the constructor
  clash.
- `cons (λ ()) none` where the index of the absurd lambda's domain comes
  from the constructor's result type. agx checks the argument before it
  learns that index.
