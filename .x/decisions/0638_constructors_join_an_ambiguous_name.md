# Constructors join an ambiguous name

`Algebra.Properties.Semiring.Binomial` opens `Semiring S`, then
`Data.Nat.Base`, then `Data.Fin.Base using (zero; suc)`, and defines

```agda
term₁ : (n : ℕ) → Fin (suc (suc n)) → Carrier
term₁ n zero    = 0#
term₁ n (suc k) = x * (binomialTerm n k)
```

agx reported "incomplete pattern matching: no clause covers (n) (zero (suc
n))", and so did `CommutativeSemiring.Binomial`. The repro needs the field,
both constructors, and nothing else:

```agda
module _ (P : Pointed) where   -- a record with a field `zero`
  open Pointed P
  open Nat using (zero; suc)
  open Fin using (zero; suc)

  first : (n : Nat) → Fin (suc (suc n)) → Carrier
  first n zero = point
  first n (suc k) = point
```

Opening `Nat` made `zero` ambiguous between the field and `Nat.zero`.
`Imports.overlay` then kept an ambiguous entry unchanged when the added
binding was compatible with one of its candidates, so `Fin.zero` was
dropped. The pattern `zero` resolved to `Nat.zero` alone and could not
match at `Fin`.

Agda's scope keeps every binding a name reaches. In a pattern,
`resolvePatternIdentifier` looks only at constructors and pattern synonyms,
so the field does not take part and both constructors remain. agx's
`Session.pattern_entity` already filters the candidates that way. Now
`overlay` adds the constructors of an opening to the constructor candidate
of an ambiguous name, and the pattern synonyms to its synonym candidate, as
it does for a name that is not ambiguous. Another compatible binding that
is already a candidate is kept as before.

Pinned Agda 2.8.0 accepts the constructor repro and the same shape with
pattern synonyms `none` for `Nat.zero` and `Fin.zero`. agx rejected both
and now accepts them (`imports` tests).

The stdlib sweep goes from 1,047 to 1,049 modules accepted at the same
base, with no regressions: the two `Binomial` modules.
