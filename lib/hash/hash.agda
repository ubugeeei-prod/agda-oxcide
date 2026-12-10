{-# OPTIONS --safe --without-K #-}

module hash where

open import Agda.Builtin.Nat using (Nat; zero; suc; _+_)
open import Agda.Builtin.List using (List; []; _∷_)
open import Agda.Builtin.Equality using (_≡_; refl)

-- The native mix consumes words from left to right. The model records each
-- input to the mixer and abstracts away the finite-width arithmetic.
data State : Set where
  start : Nat → State
  mixed : State → Nat → State

feed : State → List Nat → State
feed state [] = state
feed state (word ∷ rest) = feed (mixed state word) rest

_++_ : List Nat → List Nat → List Nat
[] ++ right = right
(head ∷ left) ++ right = head ∷ (left ++ right)

feed-append : (state : State) (prefix suffix : List Nat) →
  feed state (prefix ++ suffix) ≡ feed (feed state prefix) suffix
feed-append state [] suffix = refl
feed-append state (word ∷ prefix) suffix = feed-append (mixed state word) prefix suffix

data ⊥ : Set where

order : (state : State) → mixed (mixed state 0) 1 ≡ mixed (mixed state 1) 0 → ⊥
order state ()

infix 4 _≤_

data _≤_ : Nat → Nat → Set where
  below : ∀ {n} → zero ≤ n
  next : ∀ {m n} → m ≤ n → suc m ≤ suc n

prefix-fits : (prefix tail : Nat) → prefix ≤ prefix + tail
prefix-fits zero tail = below
prefix-fits (suc prefix) tail = next (prefix-fits prefix tail)

-- Eight bytes remain readable when a word and its tail fit the slice.
word-fits : (tail : Nat) → 8 ≤ 8 + tail
word-fits tail = prefix-fits 8 tail
