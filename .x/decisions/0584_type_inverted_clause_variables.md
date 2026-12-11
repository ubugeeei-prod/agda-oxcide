# Type the variables of an inverted clause

`Data.List.Fresh` writes `∀[ R ⇒ (S on f) ]`, and `Relation.Nary` defines

```agda
∃⟨_⟩ : ∀ {n ls r} {as : Sets n ls} → as ⇉ Set r → Set (r ⊔ (⨆ n ls))
∃⟨_⟩ = quantₙ Unary.Satisfiable _
```

`∃⟨ R ⟩` with `R : A → A → Set` inverts `Arrows _n _as (Set _r)`
through its `suc` clause twice and its `zero` clause once
([0550](0550_inverted_calls.md)). The self-contained repro
`compat_a4/p/N5.agda` exhausted the checking budget, and the stdlib
modules reported unsolved metavariables. Pinned Agda 2.8.0 accepts both.
This record fixes three steps.

## A blocked call compared with level zero

`Unify.unify_level` solves `a ⊔ b = lzero` by equating each flexible atom
with zero. When a side was a single atom that is a blocked call, such as
`⨆ _n _ls`, that comparison came straight back to `unify_level` with the
same views. The recursion ran until the depth budget was exhausted. A
single blocked atom is now handled as other blocked calls are: inverted by
`use_injectivity`, or postponed.

## The fields of an inverted pattern

`invert_clause` solves `_as` with the clause's pattern `(a , as)`, using
fresh core metavariables for the pattern variables. The core does not
know their types. Upstream creates those metavariables with types, so a
variable of a record type with eta, such as the `⊤` of `Sets zero`, is
expanded, and the type of a variable fixes levels. In agx, the last field
stayed unsolved, and so did the levels `l` of `Set l` in `_ls`.

`Metas.adopt_record_fields` runs on each solved obligation whose solution
is the constructor of a record with eta. It walks the fields along the
constructor's telescope:

- an unsolved field that no obligation covers becomes an obligation at the
  field's type, so `settle` expands it by eta as any other;
- a field that is exactly the metavariable value of an obligation in the
  same context has that obligation's type compared with the field's type,
  as with a generalized `A : Set a`. A looser match compared unrelated
  types, and a `metas` test that expects "unsolved" then reported
  `Cat !=< Set`;
- a field that is itself such a constructor is followed;
- the type of any other field is compared with the field's type
  (`conform`).

When a round adopts a field, `settle` runs another round. The
metavariables covered by an obligation are collected once per round, from
the pending obligations, and every adopted field is added to that set. A
field is therefore adopted at most once. The first version searched only
the obligations already processed in the round, so it re-adopted fields
in every round. `Data.Container.Any` then exhausted the checking budget
in the sweep (85 s instead of 13 s), and two categories modules timed out
in the conformance shards.

## Evidence

Pinned Agda 2.8.0 and agx agree on the `metas` test:

- accepted: `∃⟨ R ⟩` with the stdlib's `Levels`, `Sets`, and `Arrows`
  over `Lift`;
- accepted: the same inside `module _ {a} {B : Set a} (S : B → B → Set)`;
- rejected: `∃⟨ P ⟩` for `P : A → A`, with `A → A !=< A → Arrows …`.

`compat_a4/p/N5.agda` now checks. `∀[ R ⇒ R ]` and `∀[ R ⇒ (S on f) ]`
check with module parameters, and with `R` and `S` generalized as in
`Data.List.Fresh` (`compat_a5/p/FR13.agda`). `Data.List.Fresh` gets
past line 81. It now stops at 217:26, where `cons _ (fromList rs) …`
leaves the head open while `fromList` is still being defined.

The stdlib sweep stays at 966 modules accepted, with no regressions. The
modules that import `Data.List.Fresh` now stop at its line 217.
