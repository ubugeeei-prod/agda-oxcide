-- Pinned Agda 2.8.0 rejects this module with [UnequalTerms].

{-# OPTIONS --safe --without-K #-}

module stale_nested where

-- A nested with-clause keeps the field's abstracted type.

open import Agda.Builtin.Nat
open import Agda.Builtin.Equality

data Maybe (A : Set) : Set where
  nothing : Maybe A
  just : A → Maybe A

data List (A : Set) : Set where
  [] : List A
  _∷_ : A → List A → List A

map : {A B : Set} → (A → B) → List A → List B
map f [] = []
map f (x ∷ xs) = f x ∷ map f xs

data MAll (P : Nat → Set) : Maybe Nat → Set where
  nothing : MAll P nothing
  just : ∀ {x} → P x → MAll P (just x)

data All (Q : Maybe Nat → Set) : List (Maybe Nat) → Set where
  [] : All Q []
  _∷_ : ∀ {x xs} → Q x → All Q xs → All Q (x ∷ xs)

stale : (P : Nat → Set) {f : Nat → Maybe Nat} (x : Nat) → MAll P (f x) → Nat
stale P x m = 0

g : (P : Nat → Set) {f : Nat → Maybe Nat} (xs : List Nat) →
  All (MAll P) (map f xs) → Nat → Nat
g P [] [] n = n
g P {f} (x ∷ xs) (px ∷ pxs) n with f x
... | nothing = n
... | just v with n
...   | zero = stale P {f} x px
...   | suc m = m
