# Cubical subtypes and partial elements compared on their faces

With the Cubical library's flags applied (decision 0526), every Cubical
module stopped at `module not found: Agda.Builtin.Cubical.Sub`. Its
subtypes compare partial elements, and agx compared those as written. This
step embeds the module. Partial elements are now compared only where their
formula holds, as upstream does.

## Rule

The rules follow pinned Agda 2.8.0.

- **Module.** `Agda.Builtin.Cubical.Sub` is embedded verbatim. Its builtins
  bind only there, under a cubical mode.
  - `SUB` introduces the postulate `Sub : {ℓ} (A : Set ℓ) (φ : I) →
    Partial φ A → SSet ℓ`.
  - `SUBIN` binds `inS`, checked against upstream's type
    `{ℓ} {A : Set ℓ} {φ : I} (x : A) → Sub A φ (λ _ → x)`.
- **`primSubOut`** reduces as upstream's `primSubOut'` does:
  - `primSubOut {u = u} x` is `u` applied to a proof when `φ` is `i1`.
  - `primSubOut (inS x)` is `x`.
  - Otherwise it is stuck, and it waits on a metavariable in `φ` or the
    element.

  Upstream's eta for `Sub` (comparing two elements by `primSubOut`) is not
  implemented. That is an incompleteness.
- **Partial elements.** A system `primPOr i j u v` that is not applied to a
  proof is a partial element of `PartialP (i ∨ j) A`. When conversion
  compares it with a lambda or another value, it follows upstream's
  `compareTermOnFace`:
  1. Write `i` in its disjunctive normal form (decision 0496).
  2. Each consistent conjunction of variable literals gives an assignment of
     endpoints. Upstream's `forallFaceMaps` builds the same assignments.
  3. Under each assignment, both sides are applied to the canonical
     irrelevant proof, and they must be equal. There the system is `u`.
  4. Then do the same for `j` and `v`.

  agx substitutes endpoints into a value by reading the value back and
  evaluating it in an environment where those variables are endpoints. If a
  face has an atom that is not a variable, the two sides must be
  syntactically equal, or the equation waits, as upstream's blocked face
  maps do.

  The rule applies only to an unapplied system, that is, at a partial
  element type. A system that is applied to a proof is compared as written.
  So agx does not equate terms at the codomain type that upstream compares
  as neutrals.

## Soundness

- An element of `Sub A φ u` is an element of `A` that agrees with `u` on
  `φ`. So `primSubOut` of it at `φ = i1` is `u` there, and
  `primSubOut (inS x)` is `x`. Upstream reduces both. `inS x` checks only
  where `λ _ → x` equals `u` on `φ`.
- Two partial elements of `Partial φ A` are equal in upstream when they agree
  under every face map of `φ`. The system's formula `i ∨ j` is `φ`, since
  the system was checked against that type. Its face maps are the union of
  those of `i` and of `j`. On a face map of `i`, the system is `u`. So the
  comparison accepts exactly the equations that upstream accepts. The
  algebra is De Morgan: the face maps come from the normal form, not from a
  Boolean case split.
- The proof argument is irrelevant, so applying both sides to the canonical
  proof loses nothing.

## Evidence

- Record [0534](0534_face_systems.md) (`facewise-sound`,
  `facewise-complete`, `dnf-sound` and `dnf-complete`, commit `ca26d035`)
  proves the face-wise comparison sound, and complete given agreement on
  the overlap, when the atoms are variable literals. This is a
  specification proof about a model.
- New `elab_test` cases cover:
  - `primSubOut (inS x) = x`, `primSubOut` at `i1`, and a stuck
    `primSubOut`;
  - `inS` against a system on every face;
  - a constant partial element against a system;
  - two systems whose clauses are in a different order;
  - systems that disagree on a face being rejected;
  - the binding errors and the declaration of `primSubOut`.

## Next

- Upstream's eta for `Sub`.
- `transp` with its side condition, then `hcomp` by type former.
