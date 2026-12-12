{-# OPTIONS --safe --without-K #-}
module nonempty where

open import Agda.Builtin.Bool
open import Agda.Builtin.Nat
open import Agda.Builtin.Equality

data Vec : Nat → Set where
  nil : Vec zero
  cons : ∀ {n} → Nat → Vec n → Vec (suc n)

firstOrZero : ∀ {n} → Bool → Vec (suc n) → Nat
firstOrZero false xs = zero
firstOrZero true (cons x xs) = x

specialize : Bool → Nat → Nat
specialize false x = zero
specialize true x = x

projection : ∀ {n} b x (xs : Vec n) → firstOrZero b (cons x xs) ≡ specialize b x
projection false x xs = refl
projection true x xs = refl
