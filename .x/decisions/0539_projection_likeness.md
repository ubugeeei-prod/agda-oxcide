# Honour --no-projection-like

Every agda2hs library sets `--no-projection-like` in its `.agda-lib` file
([decision 0526](0526_library_files.md)). agx refused the option, so none of
the 103 agda2hs modules could be checked.

## What the option changes in Agda 2.8.0

`makeProjection` (`Agda.TypeChecking.ProjectionLike`) does nothing when the
option is off. With it on, a function of shape `Γ → D Γ → C` whose clauses
satisfy its criteria (non-recursive, no absurd clauses, a shallow match on
the principal argument only, parameters unused in the body, not abstract or
opaque) stores applications without the parameters `Γ`. They are rebuilt from
the type of the principal argument. Agda calls `makeProjection` in two places:

1. after checking a function definition (`Rules.Decl`), and
2. for every copy that applying a module makes (`copyDef` in
   `TypeChecking.Monad.Signature`). The pragma options of the module that
   makes the copy decide.

agx never drops the parameters of a defined function. Its conversion,
occurrence checks, and meta solving keep the parameters. That is how Agda
behaves with `--no-projection-like`. Agda compares the remaining arguments of
a projection-like application without the parameters, but the type of the
principal argument determines them, so the two comparisons agree on
well-typed terms. The visible effect of the option that agx models is
overloaded projection resolution
([decision 0493](0493_overloaded_projections.md)). There `getDefType` (in
`TypeChecking.Records`) applies a projection-like candidate to the parameters
it reads from the principal argument's type, and it takes any other candidate
at its full type. A copy made from a record value whose type begins with the
record's parameters therefore matches only if it is projection-like.

## Rule

- `--projection-like` and `--no-projection-like` are honoured.
- A copy that applying a module makes under `--no-projection-like` is
  recorded in the session. When an overloaded projection is resolved, such a
  copy matches only if its first argument has the record type. It never
  matches through the record's parameters.
- The copying module's options decide. Using the copy from a module with
  different options changes nothing.

## Evidence

Probes against Agda 2.8.0 (`--no-libraries`):

```agda
record Box (A : Set) : Set where field from : A
record Other : Set where field from : Nat
module M {A : Set} (b : Box A) (n : Nat) where open Box b public
open M; open Other
test : Box Nat → Nat
test b = from b 0
```

Agda accepts this by default. With `--no-projection-like` it reports
`[AmbiguousOverloadedProjection] … no matching candidate found`. When `M` is
defined in an imported module with `--no-projection-like`, a default-option
importer is rejected. In the reverse arrangement, the importer is accepted.
`heads_test.ml` pins all four verdicts.

## Open questions

- With `--projection-like` agx applies only `makeProjection`'s type-shape
  test. A copy's body is one application of the original, so the clause
  criteria hold for it, except that agx does not check whether that body
  mentions the parameters.
- A copy of a projection-like copy that leaves parameters unapplied stays
  projection-like in Agda under either option. agx decides it from the
  copying module's option.
