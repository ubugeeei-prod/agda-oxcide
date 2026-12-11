-- feature: generalization_of_declared_variables/unsolved_metavariables
-- expect: accept
-- note: adapted from the Agda user manual (generalization-of-declared-variables), MIT license
module ch22_generalization_of_declared_variables.ex10_partially_solved_meta where

-- `head xs` refines the length of `xs` to `suc _n`; the leftover `_n` is
-- generalized and named `xs.n.1`.

open import Agda.Builtin.Nat
open import Agda.Builtin.Bool
open import Agda.Builtin.Equality

data Vec (A : Set) : Nat → Set where
  []  : Vec A 0
  _∷_ : ∀ {n} → A → Vec A n → Vec A (suc n)

variable
  A : Set
  n : Nat
  xs : Vec A n

sum : Vec Nat n → Nat
sum []       = 0
sum (x ∷ xs) = x + sum xs

head : Vec A (suc n) → A
head (x ∷ _) = x

lemma : head xs ≡ 1 → (0 < sum xs) ≡ true
lemma {xs = x ∷ _} refl = refl
