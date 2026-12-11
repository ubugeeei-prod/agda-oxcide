-- feature: coverage_checking/case_trees
-- expect: accept
-- The absurd clause `lookup [] ()` may be omitted: removing that node of
-- the case tree leaves every other internal node with a child.
module ch25_coverage_checking.ex18_omitted_absurd where

open import Agda.Builtin.Nat

data Vec (A : Set) : Nat → Set where
  []  : Vec A 0
  _∷_ : ∀ {n} → A → Vec A n → Vec A (suc n)

data Fin : Nat → Set where
  zero : ∀ {n} → Fin (suc n)
  suc  : ∀ {n} → Fin n → Fin (suc n)

lookup : ∀ {A n} → Vec A n → Fin n → A
lookup []       ()
lookup (x ∷ xs) zero    = x
lookup (x ∷ xs) (suc i) = lookup xs i

lookup′ : ∀ {A n} → Vec A n → Fin n → A
lookup′ (x ∷ xs) zero    = x
lookup′ (x ∷ xs) (suc i) = lookup′ xs i
