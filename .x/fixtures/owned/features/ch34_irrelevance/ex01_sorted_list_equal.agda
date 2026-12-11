-- feature: irrelevance/motivation
-- expect: accept
-- Marking an embedded proof irrelevant makes lists with different proofs
-- definitionally equal.
-- note: adapted from the Agda user manual (irrelevance), MIT license
module ch34_irrelevance.ex01_sorted_list_equal where

open import Agda.Builtin.Nat
open import Agda.Builtin.Equality

data _≤_ : Nat → Nat → Set where
  zero≤   : {n : Nat} → zero ≤ n
  suc≤suc : {m n : Nat} → m ≤ n → suc m ≤ suc n

postulate
  p₁ p₂ : 0 ≤ 1

data SList (bound : Nat) : Set where
  []    : SList bound
  scons : (head : Nat) → .(head ≤ bound) → (tail : SList head) → SList bound

l₁≡l₂ : scons 0 p₁ [] ≡ scons 0 p₂ []
l₁≡l₂ = refl
