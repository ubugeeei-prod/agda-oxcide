-- feature: coverage_checking/case_trees
-- expect: accept
-- No clause splits on the `Fin` argument, yet the missing `zero` length case
-- may be omitted: the checker finds that `Fin 0` is empty by itself.
module ch25_coverage_checking.ex19_absurd_inferred where

open import Agda.Builtin.Nat

data Fin : Nat → Set where
  zero : ∀ {n} → Fin (suc n)
  suc  : ∀ {n} → Fin n → Fin (suc n)

last : (n : Nat) → Fin n → Fin n
last (suc n) i = zero
