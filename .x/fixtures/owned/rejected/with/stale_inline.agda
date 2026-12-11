-- Pinned Agda 2.8.0 rejects this module with [UnequalTerms].

{-# OPTIONS --safe --without-K #-}

module stale_inline where

-- An inline with abstracts f x in the type of the field px.

open import Agda.Builtin.Nat

data List (A : Set) : Set where
  [] : List A
  _∷_ : A → List A → List A

map : {A B : Set} → (A → B) → List A → List B
map f [] = []
map f (x ∷ xs) = f x ∷ map f xs

data Box : Set where
  box : Nat → Box

data BAll (P : Nat → Set) : Box → Set where
  boxed : ∀ {n} → P n → BAll P (box n)

data All (Q : Box → Set) : List Box → Set where
  [] : All Q []
  _∷_ : ∀ {x xs} → Q x → All Q xs → All Q (x ∷ xs)

stale : (P : Nat → Set) {f : Nat → Box} (x : Nat) → BAll P (f x) → Nat
stale P x m = 0

g : (P : Nat → Set) {f : Nat → Box} (xs : List Nat) →
  All (BAll P) (map f xs) → Nat
g P [] [] = 0
g P {f} (x ∷ xs) (px ∷ pxs) with box v ← f x = stale P {f} x px
