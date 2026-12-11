# Type an untyped datatype parameter from the constructors

`Codata.Sized.Conat.Bisimilarity` declares

```agda
data _⊢_≈_ i : (m n : Conat ∞) → Set where
  zero : i ⊢ zero ≈ zero
  suc  : ∀ {m n} → Thunk^R _⊢_≈_ i m n → i ⊢ suc m ≈ suc n
```

The parameter `i` has no type. The constructor `suc` makes it a `Size`.
agx required the header's metavariables to be solved before the
constructors were checked, and reported "this implicit argument cannot be
inferred" at `i`. Twelve stdlib modules stopped there.

`5df3040d` already deferred a record header's metavariables until the
fields are checked. `Datatypes.data_header` now defers a datatype's
header in the same way when one of its parameters is written without a
type. `Datatypes.data` settles those metavariables once every constructor
is checked, through the `also` ranges of `finish_declaration`, as
`Records.record` does. A header whose parameters are all typed still
settles at once.

Pinned Agda 2.8.0 and agx agree on the `datatypes` test:

- accepted: `data D i : Set where c : P i → D i`, the same with an index,
  and the same with the header declared before the constructors;
- rejected: `data D i : Set where c : D i`, where nothing fixes the type
  of `i` (Agda reports `UnsolvedMetaVariables`).

The stdlib sweep goes from 976 to 984 modules accepted, with no
regressions. Newly accepted: the `Bisimilarity` and `Properties` modules
of `Codata.Sized.Conat` and `Codata.Sized.Delay`, `Codata.Sized.Cofin` and
its `Literals`, and both `BooleanAlgebra.Expression` modules. The other
modules that stopped at `Conat.Bisimilarity` now stop later.
