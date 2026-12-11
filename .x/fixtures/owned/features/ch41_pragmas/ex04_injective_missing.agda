-- feature: pragmas/injective
-- expect: reject
-- agda-error: [SplitError.UnificationStuck]
-- Without the pragma, `Fin m ≡ Fin n` cannot be unified by injectivity.
module ch41_pragmas.ex04_injective_missing where

open import Agda.Builtin.Equality
open import Agda.Builtin.Nat

data Fin : Nat → Set where
  zero : {n : Nat} → Fin (suc n)
  suc  : {n : Nat} → Fin n → Fin (suc n)

Fin-injective : {m n : Nat} → Fin m ≡ Fin n → m ≡ n
Fin-injective refl = refl
