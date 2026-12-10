# 0099: Obligations are settled again after postponed equations

## Decision

Finishing a declaration settles the type obligations of metavariables and
retries postponed equations, and repeats both until neither solves anything
more. Only then are unsolved metavariables reported.

## Rationale

The obligations were settled once, before the postponed equations were
retried. In `invert r ∘ g` the family `C` of the composition is solved only
by a retried equation; the universe level in the type of `C` is an
obligation on `C`, and with `C` solved after the obligations were settled it
stayed open and was reported as an implicit argument that cannot be
inferred. `Relation.Nullary.Decidable.Core` failed on this, with 454 modules
behind it.

## Evidence

A named case in `metas_test` checks `invert r ∘ g` with the dependent
composition of the standard library. Upstream Agda 2.8.0 accepts the source.
`Relation.Nullary.Decidable.Core` of the fixture checks.
