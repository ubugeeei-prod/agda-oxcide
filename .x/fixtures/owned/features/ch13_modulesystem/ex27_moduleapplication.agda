-- feature: module_system/module_application
-- expect: accept
module ch13_modulesystem.ex27_moduleapplication where

-- `module SortNat = Sort Nat leq` instantiates the parameters, giving a new
-- module whose definitions no longer take them.

open import Agda.Builtin.Bool
open import Agda.Builtin.List
open import Agda.Builtin.Nat
open import Agda.Builtin.Equality

module Sort (A : Set) (_≤_ : A → A → Bool) where
  insert : A → List A → List A
  insert x [] = x ∷ []
  insert x (y ∷ ys) with x ≤ y
  ... | true  = x ∷ y ∷ ys
  ... | false = y ∷ insert x ys

  sort : List A → List A
  sort []       = []
  sort (x ∷ xs) = insert x (sort xs)

leqNat : Nat → Nat → Bool
leqNat m n = m < suc n

module SortNat = Sort Nat leqNat

sorted : SortNat.sort (3 ∷ 1 ∷ 2 ∷ []) ≡ 1 ∷ 2 ∷ 3 ∷ []
sorted = refl
