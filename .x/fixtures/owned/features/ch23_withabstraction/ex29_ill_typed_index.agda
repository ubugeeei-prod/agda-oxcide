-- feature: with_abstraction/ill_typed
-- expect: reject
-- agda-error: [UnequalTerms]
-- Abstracting `n` from the goal `x ≡ t n` cannot also abstract it from
-- the type of `x`; `refl` then fails to check.
module ch23_withabstraction.ex29_ill_typed_index where

open import Agda.Builtin.Nat
open import Agda.Builtin.Equality

data T : Nat → Set where
  t : (n : Nat) → T n

f : (n : Nat) (x : T n) → x ≡ t n
f n x with n
... | m = refl
