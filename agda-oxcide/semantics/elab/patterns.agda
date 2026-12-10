{-# OPTIONS --safe --without-K #-}

module patterns where

open import Agda.Builtin.Nat using (zero; suc) renaming (Nat to ℕ)
open import Agda.Builtin.List using (List; []; _∷_)
open import Agda.Builtin.Maybe using (Maybe; just; nothing)
open import Agda.Builtin.Equality using (_≡_; refl)

module Qualified where
  data Triple : Set where
    _◁_▷_ : ℕ → ℕ → ℕ → Triple

first-qualified : Qualified.Triple → ℕ
first-qualified (x Qualified.◁ y ▷ z) = x

first-qualified-β : first-qualified (zero Qualified.◁ suc zero ▷ zero) ≡ zero
first-qualified-β = refl

-- The patterns written for a constructor are aligned with its fields. A
-- hidden field that has no pattern gets a wildcard; an explicit field must
-- have one.

data Visibility : Set where
  explicit hidden : Visibility

data Pattern : Set where
  wildcard : Pattern
  written : ℕ → Pattern

record Given : Set where
  constructor _∶_
  field
    visibility : Visibility
    shape : Pattern

size : ∀ {A : Set} → List A → ℕ
size [] = 0
size (_ ∷ xs) = suc (size xs)

cons : Pattern → Maybe (List Pattern) → Maybe (List Pattern)
cons p nothing = nothing
cons p (just ps) = just (p ∷ ps)

align : List Visibility → List Given → Maybe (List Pattern)
align [] [] = just []
align [] (_ ∷ _) = nothing
align (explicit ∷ fs) [] = nothing
align (explicit ∷ fs) ((explicit ∶ p) ∷ gs) = cons p (align fs gs)
align (explicit ∷ fs) ((hidden ∶ p) ∷ gs) = nothing
align (hidden ∷ fs) [] = cons wildcard (align fs [])
align (hidden ∷ fs) ((hidden ∶ p) ∷ gs) = cons p (align fs gs)
align (hidden ∷ fs) ((explicit ∶ p) ∷ gs) =
  cons wildcard (align fs ((explicit ∶ p) ∷ gs))

-- A successful alignment yields exactly one pattern per field.
align-size : ∀ fs gs ps → align fs gs ≡ just ps → size ps ≡ size fs
align-size [] [] .[] refl = refl
align-size (explicit ∷ fs) ((explicit ∶ p) ∷ gs) ps eq with align fs gs in rest
align-size (explicit ∷ fs) ((explicit ∶ p) ∷ gs) .(p ∷ qs) refl | just qs
  rewrite align-size fs gs qs rest = refl
align-size (hidden ∷ fs) [] ps eq with align fs [] in rest
align-size (hidden ∷ fs) [] .(wildcard ∷ qs) refl | just qs
  rewrite align-size fs [] qs rest = refl
align-size (hidden ∷ fs) ((hidden ∶ p) ∷ gs) ps eq with align fs gs in rest
align-size (hidden ∷ fs) ((hidden ∶ p) ∷ gs) .(p ∷ qs) refl | just qs
  rewrite align-size fs gs qs rest = refl
align-size (hidden ∷ fs) ((explicit ∶ p) ∷ gs) ps eq
  with align fs ((explicit ∶ p) ∷ gs) in rest
align-size (hidden ∷ fs) ((explicit ∶ p) ∷ gs) .(wildcard ∷ qs) refl | just qs
  rewrite align-size fs ((explicit ∶ p) ∷ gs) qs rest = refl

-- A constructor with only hidden fields needs no pattern at all.
_ : align (hidden ∷ hidden ∷ []) [] ≡ just (wildcard ∷ wildcard ∷ [])
_ = refl

-- Too many patterns, and a missing explicit one, are errors.
_ : align [] ((explicit ∶ wildcard) ∷ []) ≡ nothing
_ = refl

_ : align (explicit ∷ []) [] ≡ nothing
_ = refl

-- Named hidden patterns, which may skip earlier hidden fields, and the
-- grouping of with-clauses are covered by the executable cases.
