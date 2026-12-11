# Infer an omitted cone apex

About eleven agda-categories modules stopped with "unsolved metavariable"
at a `Cone` or `Cocone` record expression whose hidden field `{N}` is
omitted: `Diagram/Equalizer/Limit` 56:63, `Object/Product/Indexed/Properties`
47:43, `Object/Initial/Colimit` 21:24, and the modules that import them.
A small record expression with an omitted hidden field already checked.
Cutting the real modules down to minimal sources showed three independent
causes. A fourth change fixes the standard library module
`Data.Vec.Relation.Unary.Any.Properties` 55:18, and a fifth fixes
`Category/Indiscrete` and `Theory/Lawvere/Instance/Triv`. Pinned Agda 2.8.0
accepts every source below.

## Fields of an outer metavariable, settled inside a lambda

`Initial/Colimit` gives `!` as `rep record { coapex = … }`. `!-unique` passes
the omitted cocone `_K` and an absurd lambda `λ { {()} }`, and the type of
the lambda mentions `_K`. The lambda is a nested definition. When it
finished, `settle` expanded `_K` and its field records by eta. The new
field metavariables fell inside the lambda's range, so the lambda required
them to be solved. Only the comparison of `!-unique`'s result with the
field `!`, which comes later, determines them. Agda requires metavariables
to be solved only at the end of the declaration.

Each core metavariable now has a `birth`: its own number, or the birth of
the metavariable it stands in for. `Metas.expand_eta` gives its field
metavariables the birth of the expanded one, and `Unify.narrow` does the
same for its restriction. Within a nested definition (`nesting > 0`),
`Metas.unsolved` leaves a metavariable born before the definition's start
to the enclosing declaration. That declaration's range covers it, and the
outermost declaration, at nesting zero, still reports it. The `metas`
test accepts the self-contained cocone source and rejects an absurd lambda
whose outer record metavariable nothing determines.

## A record slot fixed by one field equation

`Product/Indexed/Properties` matches `lift ≡.refl` in a hom-set of
`liftC (Discrete I)`. The index equation is `lower X = lower Y`. The
unifier refined `Y` to `lift (lower X)` but kept `Y` bound, so `Y` stayed
an argument of new metavariables. The spine of `identityˡ`'s `{f}` then
contained a constructor, so the equation `_f … = f (lower X)` was not a
pattern. A partially refined slot must stay bound only while its new
value still projects the old slot. Otherwise it is now a definition, as
upstream's eta expansion of the variable makes it. The `indices` test
covers `Q (lower X) (lower Y)` with `q {_}` and with a named `q {lower Y}`.

## Index arguments of an inverted constructor pattern

`Equalizer/Limit` compares `ψ (lift 1F)` with `g ∘ arr`, where `ψ` is
`λ { (lift 0F) → arr ; (lift 1F) → g ∘ arr }`.
[0550](0550_injectivity_inversion_in_unify.md) inverts the second clause
and builds `lift (suc {_n} (zero {_m}))` with fresh metavariables for the
pattern variables. In upstream's clause, `n` and `m` are dot patterns,
because `Fin 2` fixes them. After the comparison, `invert_clause` now
types each constructor it built for an argument. It instantiates the
constructor's type with the parameters of the argument's type and the
built fields, recurses into the fields, and compares the result with the
argument's type. That solves `_n := 1` and `_m := 0`. A mismatch leaves
the equation as before.
[0584](0584_type_inverted_clause_variables.md) handles record fields
through obligations. This change covers index fields of ordinary data.
The `metas` test inverts `g : Fin 2 → Two` through both clauses, and
rejects a numeral argument that the type leaves open.

## Index arguments of an inner indexed constructor

[0210](0210_linear_constructor_indices.md) omits the equation for a field
that a constructor's indices fix linearly. `here : ∀ {n x} {xs : Vec A n} →
P x → Any P (x ∷ xs)` has the indices `suc n` and `_∷_ {n} x xs`. Here
`n` occurs twice, and `_∷_` belongs to indexed data, so nothing was
certified, and `here p ≡ here q → p ≡ q` asked for K on `n = n`. The type
of `xs` fixes the hidden argument of `_∷_`, which `_∷_`'s own index fields
record. The linearity check now skips such arguments and accepts
constructors of indexed data. Agda's "cannot generalize over the indices"
cases stay rejected: `Diagonal n n` and `Pair (suc m) (suc (m + n))`. The
`indices` test and `indices.agda` carry `here-injective`.

## An occurrence that is not strongly rigid

`Category/Indiscrete` gives `id = _` and `_∘_ = _` into `Lift ℓ ⊤`. Its
`identity² = refl` compares `_∘ … (_id a) (_id a)` with `_id a` before
`settle` solves both by eta. Solving `_id` found `_id` again inside the
spine of `_∘`, and `Rename` raised `Mismatch`. Upstream's occurs check
fails only for a strongly rigid occurrence. Under another metavariable or
a stuck call, the occurrence may still vanish, so the equation waits.
Renaming a metavariable's spine or a stuck call's spine now turns the
self-occurrence into `Exit`, an undecided solution. A rigid occurrence,
as in `x ≡ suc x`, still fails. A `unify` test expected `Mismatch` for
`_d p 1 p = p` with a kept `p`. It now expects the equation to wait, with
`_d` unsolved. The `metas` test accepts `Indiscrete` and
`p refl refl : x ≡ f x → x ≡ zero → ℕ`. It reports the metavariable of
`p refl` as unsolved, as Agda does.

## Evidence

The testbox corpus (32 vCPU, 30 s per module) at `b79f9e7f` and with these
changes:

| Corpus | Before | After |
| --- | ---: | ---: |
| agda-categories | 425 / 502 | 437 / 502 |
| standard library | 972 / 1187 | 975 / 1187 |
| Agda fixture | 8 / 36 | 8 / 36 |

The fifteen agda-categories modules gained include the targets
`Diagram/Equalizer/Limit`, `Object/Product/Indexed/Properties`,
`Object/Initial/Colimit`, `Object/Product/Limit`, `Object/Terminal/Limit`,
`Category/Indiscrete`, and `Category/Complete/Properties/Construction`. The
standard library gains `Data.Vec.Relation.Unary.Any.Properties` and both
`Relation.Binary.Reasoning` partial-setoid modules. No module was lost
other than three timeouts: `Category/Cocartesian`, `Cocartesian/Bundle`
and `Cocomplete/Finitely`. These sit at the limit on both sides.
Checked alone with `--jobs 1` on arm64, `Category/Cocartesian` takes
241.8G instructions and 29.3 s of user time before and 242.8G (+0.4%) and
29.6 s after. Other single-module measurements are within noise:
`Data/Nat/Properties` 3.40G/3.39G, `Data/List/Properties` 5.78G/5.81G,
`Construction/Properties/Kleisli` 43.64G/43.68G. Peak RSS grows by at most
0.6%, from the field added to each metavariable.

## Open questions

- `Data.List.Relation.Unary.Unique.Setoid.Properties` 86:74 writes
  `[] {S = U}`. Agda names a copied constructor's hidden parameters after
  the module that re-exports it, and agx keeps the original datatype's
  names.
- `T = ∀ {A} (f : B → A) → ! ≡ f` with `! : {A : Set} → B → A` leaves the
  universe level that `used_function_sort` makes for the codomain
  unsolved. As the body of `u f = ! ≡ f : Set`, it checks. Upstream
  learns the level of `_≡_` by comparing the sorts of `B → _x` and `_A`.
