# Read binder patterns as clause patterns

`Data.Nat.Primality` binds `λ (composite d<n d∣n) → upto d<n
recompute-nonTrivial d∣n`. `composite` is a pattern synonym for the record
constructor `hasNonTrivialDivisor {divisor = d}`, whose irrelevant instance
field `.{{nontrivial}}` is not written. agx read a binder pattern as a
mixfix tree: it reported a synonym as "not a constructor", and it required
every field to be written. This lifts the open question of
[0080](0080_pattern_binders_and_module_names.md).

A lambda, let, telescope, or using binder pattern is now parsed as a clause
pattern and aligned with the constructor's fields as a clause pattern is.
Synonyms, hidden fields given by position or by name, and hidden fields
left out (as wildcards) are accepted. Each name still becomes a definition
whose value is the projection. A missing explicit field is reported as too
few arguments. Literals, dot, absurd, and as-patterns are still refused.

In a lambda binder, an instance field, written or not, is an instance
candidate in the body, as it is for the variables of a clause pattern. An
irrelevant instance field serves only irrelevant goals: the candidate
carries a flag, and instance search skips it for a relevant goal outside
erased checking. Naming an irrelevant field in a lambda binder stays
unsupported, because agx has no irrelevant projection.

Probes against pinned Agda 2.8.0 agree on the accepted synonym, hidden, and
instance forms and on rejecting a relevant goal that only an irrelevant
field could satisfy. The binder tests pin them. `Data.Nat.Primality` now
checks.
