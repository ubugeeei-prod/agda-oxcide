{-# OPTIONS --safe --without-K #-}

module upstream_case where

open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.Equality using (_≡_; refl)
open import Agda.Builtin.List using (List; []; _∷_)
open import Agda.Builtin.Nat using (Nat; zero; suc; _==_)

-- Model each distinct relative path by a distinct natural number. The
-- staged inputs are the selected source followed by its dependencies.
absent : Nat → List Nat → Bool
absent path [] = true
absent path (other ∷ rest) with path == other
... | true = false
... | false = absent path rest

distinct : List Nat → Bool
distinct [] = true
distinct (path ∷ rest) with absent path rest
... | true = distinct rest
... | false = false

data Member (path : Nat) : List Nat → Set where
  here : ∀ {rest} → Member path (path ∷ rest)
  there : ∀ {other rest} → Member path rest → Member path (other ∷ rest)

same : ∀ path → (path == path) ≡ true
same zero = refl
same (suc path) = same path

present : ∀ {path paths} → Member path paths → absent path paths ≡ false
present {path} here rewrite same path = refl
present {path} {other ∷ rest} (there member) with path == other
... | true = refl
... | false = present member

_++_ : List Nat → List Nat → List Nat
[] ++ ys = ys
(x ∷ xs) ++ ys = x ∷ (xs ++ ys)

-- Repeating the source or any later dependency invalidates the whole row.
duplicate : ∀ before {path rest} → Member path rest →
  distinct (before ++ (path ∷ rest)) ≡ false
duplicate [] member rewrite present member = refl
duplicate (first ∷ before) {path} {rest} member
  with absent first (before ++ (path ∷ rest))
... | true = duplicate before member
... | false = refl
