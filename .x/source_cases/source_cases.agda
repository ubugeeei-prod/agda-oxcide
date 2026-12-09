{-# OPTIONS --safe --without-K #-}

module source_cases where

open import Agda.Builtin.Nat using (zero; suc; _==_) renaming (Nat to ℕ)
open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.List using (List; []; _∷_)
open import Agda.Builtin.Equality using (_≡_; refl)

-- A rejection counts only when its message contains the expected fragment.
-- The search is a prefix test tried at every position.

infixr 5 _++_

_++_ : List ℕ → List ℕ → List ℕ
[] ++ ys = ys
(x ∷ xs) ++ ys = x ∷ (xs ++ ys)

infixr 6 _∧_

_∧_ : Bool → Bool → Bool
true ∧ b = b
false ∧ b = false

infixr 5 _∨_

_∨_ : Bool → Bool → Bool
true ∨ b = true
false ∨ b = b

prefix : (fragment text : List ℕ) → Bool
prefix [] text = true
prefix (f ∷ fs) [] = false
prefix (f ∷ fs) (t ∷ ts) = (f == t) ∧ prefix fs ts

contains : (text fragment : List ℕ) → Bool
contains [] fragment = prefix fragment []
contains (t ∷ ts) fragment = prefix fragment (t ∷ ts) ∨ contains ts fragment

==-refl : ∀ n → (n == n) ≡ true
==-refl zero = refl
==-refl (suc n) = ==-refl n

-- A text begins with each of its prefixes.
prefix-++ : ∀ fs ts → prefix fs (fs ++ ts) ≡ true
prefix-++ [] ts = refl
prefix-++ (f ∷ fs) ts rewrite ==-refl f | prefix-++ fs ts = refl

-- The empty fragment occurs in every text.
contains-empty : ∀ text → contains text [] ≡ true
contains-empty [] = refl
contains-empty (t ∷ ts) = refl

-- A fragment occurs wherever it is placed: after any lead and before any
-- tail. So an expected reason is found whatever surrounds it in a message.
contains-middle : ∀ lead fs tail → contains (lead ++ (fs ++ tail)) fs ≡ true
contains-middle [] [] tail = contains-empty tail
contains-middle [] (f ∷ fs) tail rewrite ==-refl f | prefix-++ fs tail = refl
contains-middle (l ∷ lead) fs tail
  rewrite contains-middle lead fs tail = ∨-true (prefix fs (l ∷ lead ++ (fs ++ tail)))
  where
  ∨-true : ∀ b → b ∨ true ≡ true
  ∨-true true = refl
  ∨-true false = refl

-- Nothing longer than a text occurs in it.
_ : contains (1 ∷ 2 ∷ []) (1 ∷ 2 ∷ 3 ∷ []) ≡ false
_ = refl

-- A fragment must be contiguous.
_ : contains (1 ∷ 2 ∷ 3 ∷ []) (1 ∷ 3 ∷ []) ≡ false
_ = refl

-- That a source is checked by the real pipeline is covered by the executable
-- cases; this proves only the search used to compare messages.
