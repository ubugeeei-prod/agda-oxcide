# Eliminate from Prop only into Prop or by an absurd match

The Prop lane is adding `--prop`. Under it, any two proofs of a proposition
are definitionally equal. Agda 2.8.0 therefore allows a match on a datatype
in `Prop` only when the result type is in `Prop`, or when the match is
absurd (`SplitInProp`, "Cannot split on datatype in Prop unless target is
in Prop"). This record states why that restriction is needed and why it is
enough, so the implementation can be checked against it.

## What is proved

Module `PropElimination` of
[`patterns.agda`](../../agda-oxcide/semantics/elab/patterns.agda) reads a
proposition as a type of canonical proofs that the checker identifies. An
eliminator `f : P → B` is consistent with definitional irrelevance when it
`Respects` the identification: it sends any two proofs to equal results.

- `into-irrelevant`: an eliminator into an irrelevant type always respects
  it. This is the case of a target in `Prop`.
- `from-empty`: an eliminator from an empty proposition always respects it,
  whatever the target, including `Set`. This is the absurd match.
- `TwoProofs.inconsistent`: for a proposition with two constructors, the
  large elimination that sends one to `⊤` and the other to `⊥` cannot
  respect irrelevance, or `⊤` would be `⊥`.
- `RelevantField.inconsistent`: for a proposition with one constructor and
  a field of `ℕ`, projecting the field cannot respect irrelevance, or `0`
  would be `1`. So having a single constructor is not enough.

## Evidence from pinned Agda

With `data Two : Prop where l r : Two`, `data Empty : Prop where`, and
`data Boxed : Prop where box : Nat → Boxed`, pinned Agda 2.8.0:

- rejects `f : Two → Set` by `f l = ⊤`, `f r = ⊥` with `SplitInProp`;
- accepts `g : Empty → Set` by `g ()`;
- accepts `h : Two → Two`, which swaps the constructors;
- rejects `u : Boxed → Nat` by `u (box n) = n` with `SplitInProp`;
- accepts `k : Boxed → Two` by `k (box n) = l`.

Agda accepts `Boxed` itself, so a datatype in `Prop` can have fields
outside `Prop`; only matching on it is restricted.

## Scope

The model omits definitional irrelevance in conversion, sorts and universe
levels, records in `Prop`, and matches on indices. It is a specification
proof about the model. agx refuses `--prop` at this commit, so there is no
implementation to compare. When `--prop` lands, the five programs above
are the conformance cases to add.
