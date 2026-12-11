-- feature: with_abstraction/pattern_repetition
-- expect: accept
-- When `...` cannot be used, parent patterns may be repeated as `_` if
-- their variables are not needed.
-- note: adapted from the Agda user manual (with-abstraction), MIT license
module ch23_withabstraction.ex14_underscore_repetition where

open import Agda.Builtin.Bool
open import Agda.Builtin.Nat
open import Agda.Builtin.Equality

record R : Set where
  coinductive
  field
    f : Bool
    n : Nat

data P (r : R) : Nat → Set where
  fTrue : R.f r ≡ true → P r zero
  nSuc  : P r (suc (R.n r))

data Q : (b : Bool) (n : Nat) → Set where
  true! : Q true zero
  suc!  : ∀ {b n} → Q b (suc n)

test : (r : R) {n : Nat} (p : P r n) → Q (R.f r) n
test r nSuc       = suc!
test r (fTrue p)  with R.f r
test _ (fTrue ())    | false
test _ _             | true  = true!
