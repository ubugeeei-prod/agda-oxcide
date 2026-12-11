-- Pinned Agda 2.8.0 rejects this module with [IllTypedPatternAfterWithAbstraction].

{-# OPTIONS --safe --without-K #-}

module forced_name where

-- b is forced to a, whose type changes under the abstraction, so the
-- name b is ill-typed in the with-clause.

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

data Eq (A : Set) (a : A) : A → Set where
  rfl : Eq A a a

k : (P : Nat → Set) (f : Nat → Maybe Nat) (n : Nat) (a b : MAll P (f n)) →
  Eq (MAll P (f n)) a b → Nat
k P f n a b rfl with f n
... | nothing = 0
... | just v = stale P {f} n b
