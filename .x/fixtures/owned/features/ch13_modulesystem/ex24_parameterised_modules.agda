-- feature: module_system/parameterised_modules
-- expect: accept
-- note: adapted from the Agda user manual (module-system), MIT license
module ch13_modulesystem.ex24_parameterised_modules where

-- Module parameters are abstracted over every definition; outside, they
-- become explicit leading arguments of `Sort.insert` and `Sort.sort`.

open import Agda.Builtin.Bool
open import Agda.Builtin.List
open import Agda.Builtin.Nat

module Sort (A : Set) (_≤_ : A → A → Bool) where
  insert : A → List A → List A
  insert x [] = x ∷ []
  insert x (y ∷ ys) with x ≤ y
  ... | true  = x ∷ y ∷ ys
  ... | false = y ∷ insert x ys

  sort : List A → List A
  sort []       = []
  sort (x ∷ xs) = insert x (sort xs)

sortNat : List Nat → List Nat
sortNat = Sort.sort Nat (λ m n → m < suc n)

outsideType : (A : Set) (_≤_ : A → A → Bool) → List A → List A
outsideType = Sort.sort
