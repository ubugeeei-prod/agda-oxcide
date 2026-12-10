{-# OPTIONS --safe --without-K #-}

module inline where

open import Agda.Builtin.Equality using (_≡_; refl)
open import Agda.Builtin.List using (List; []; _∷_)
open import Agda.Builtin.Nat using (Nat; zero; suc)

Bytes : Set
Bytes = List Nat

data Inline : Nat → Set where
  end : ∀ {capacity} → Inline capacity
  byte : ∀ {capacity} → Nat → Inline capacity → Inline (suc capacity)

unpack : ∀ {capacity} → Inline capacity → Bytes
unpack end = []
unpack (byte head tail) = head ∷ unpack tail

prepend : ∀ head {left right : Bytes} →
  left ≡ right → (head ∷ left) ≡ (head ∷ right)
prepend head refl = refl

data Storage (capacity : Nat) : Bytes → Set where
  packed : ∀ {bytes} (value : Inline capacity) →
    unpack value ≡ bytes → Storage capacity bytes
  shared : (bytes : Bytes) → Storage capacity bytes

own : (capacity : Nat) (bytes : Bytes) → Storage capacity bytes
own capacity [] = packed end refl
own zero (head ∷ tail) = shared (head ∷ tail)
own (suc capacity) (head ∷ tail) with own capacity tail
... | packed value agrees = packed (byte head value) (prepend head agrees)
... | shared bytes = shared (head ∷ bytes)

read : ∀ {capacity bytes} → Storage capacity bytes → Bytes
read (packed value agrees) = unpack value
read (shared bytes) = bytes

preserves-bytes : ∀ {capacity bytes} (stored : Storage capacity bytes) →
  read stored ≡ bytes
preserves-bytes (packed value agrees) = agrees
preserves-bytes (shared bytes) = refl

-- The bounded spine models the capacity and exact byte sequence. Native
-- tests exercise the word layout, borrowed ranges, and spill identity.
