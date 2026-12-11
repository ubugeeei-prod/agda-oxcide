-- feature: coverage_checking/indexed_types
-- expect: accept
-- When every constructor's index conflicts, a single absurd clause is
-- required, as for an empty type.
module ch25_coverage_checking.ex17_indexed_absurd where

open import Agda.Builtin.Nat

data ⊥ : Set where

data Fin : Nat → Set where
  zero : ∀ {n} → Fin (suc n)
  suc  : ∀ {n} → Fin n → Fin (suc n)

no-fin-zero : Fin 0 → ⊥
no-fin-zero ()
