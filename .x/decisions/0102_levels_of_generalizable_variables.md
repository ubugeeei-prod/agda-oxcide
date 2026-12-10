# 0102: A level that a generalizable variable's type leaves open

## Decision

When a generalizable variable is bound for a signature and its type still
has an unsolved metavariable of type `Level`, as in `Whatever : Set _`, that
level is generalized too: it becomes a hidden level directly before the
variable.

The type of a generalizable variable is elaborated in the source it was
declared in, on a copy of the state. What that elaboration records —
obligations above all — is now carried back.

## Rationale

`¬[x≢x] : .(x ≢ x) → Whatever` in
`Relation.Binary.PropositionalEquality.Core` uses a variable declared as
`Whatever : Set _`. Upstream generalizes over what the type of a variable
leaves open. Only levels are handled here: a metavariable of another type
stays an error.

The obligations recorded while a variable's type was elaborated were dropped
with the copy of the state. An obligation is what makes a metavariable's
solution agree with its type, universe level included, so such a solution
went unchecked. No source was found that this accepted wrongly, but nothing
stood in its way.

## Evidence

A named case in `definitions_test` uses such a variable at three universes,
gives the level by position, and uses the variable as the type of another
argument; a variable whose type fixes its level takes no level argument.
Upstream Agda 2.8.0 agrees. 72 of the 1,187 modules of the standard library
fixture check.
