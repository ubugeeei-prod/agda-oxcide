{-# OPTIONS --safe --without-K #-}

module text where

open import Agda.Builtin.Equality using (_≡_; refl)
open import Agda.Builtin.List using (List; []; _∷_)
open import Agda.Builtin.Nat using (Nat; zero; suc)

data _<_ : Nat → Nat → Set where
  first : {n : Nat} → zero < suc n
  next : {m n : Nat} → m < n → suc m < suc n

-- A scalar is below the surrogate block, or above it and below U+110000.
data Scalar : Set where
  low : (code : Nat) → code < 55296 → Scalar
  high : (code : Nat) → 57343 < code → code < 1114112 → Scalar

Text : Set
Text = List Scalar

infixr 5 _++_

_++_ : {A : Set} → List A → List A → List A
[] ++ ys = ys
(x ∷ xs) ++ ys = x ∷ (xs ++ ys)

append : Text → Text → Text
append = _++_

-- Immutability and well-formed scalars are represented by the model's types.
-- Native UTF-8 encoding, byte offsets, allocation, and ownership are separate
-- conformance obligations, not established by these sequence laws.
append-empty : (value : Text) → append value [] ≡ value
append-empty [] = refl
append-empty (scalar ∷ rest) rewrite append-empty rest = refl

append-assoc : (a b c : Text) → append (append a b) c ≡ append a (append b c)
append-assoc [] b c = refl
append-assoc (scalar ∷ rest) b c rewrite append-assoc rest b c = refl

record View (parent : Text) : Set where
  constructor view
  field
    prefix selected suffix : Text
    origin : parent ≡ prefix ++ (selected ++ suffix)

detach : {parent : Text} → View parent → Text
detach = View.selected

detach-preserves-scalars : {parent : Text} (borrowed : View parent) →
  detach borrowed ≡ View.selected borrowed
detach-preserves-scalars borrowed = refl

fold : {A : Set} → (A → Scalar → A) → A → Text → A
fold action initial [] = initial
fold action initial (scalar ∷ rest) = fold action (action initial scalar) rest

fold-append : {A : Set} (action : A → Scalar → A) (initial : A) (a b : Text) →
  fold action initial (append a b) ≡ fold action (fold action initial a) b
fold-append action initial [] b = refl
fold-append action initial (scalar ∷ rest) b =
  fold-append action (action initial scalar) rest b
