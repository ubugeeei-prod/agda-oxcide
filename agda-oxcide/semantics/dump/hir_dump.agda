{-# OPTIONS --safe --without-K #-}

module hir_dump where

open import Agda.Builtin.Equality using (_≡_; refl)
open import Agda.Builtin.List using (List; []; _∷_)
open import Agda.Builtin.Maybe using (Maybe; nothing; just)
open import Agda.Builtin.Nat using (Nat; zero; suc)

-- A successful traversal budgets each emission in the input order.
data Fits : Nat → List Nat → Set where
  empty : ∀ {remaining} → Fits remaining []
  emit : ∀ {remaining first rest} →
    Fits remaining rest → Fits (suc remaining) (first ∷ rest)

budget : ∀ remaining emissions → Maybe (Fits remaining emissions)
budget remaining [] = just empty
budget zero (first ∷ rest) = nothing
budget (suc remaining) (first ∷ rest) with budget remaining rest
... | nothing = nothing
... | just fits = just (emit fits)

render : ∀ {remaining emissions} → Fits remaining emissions → List Nat
render empty = []
render (emit {first = first} smaller) = first ∷ render smaller

preserve-order : ∀ {remaining emissions} (fits : Fits remaining emissions) →
  render fits ≡ emissions
preserve-order empty = refl
preserve-order (emit smaller) rewrite preserve-order smaller = refl

zero-budget-rejects-nonempty : ∀ first rest →
  budget zero (first ∷ rest) ≡ nothing
zero-budget-rejects-nonempty first rest = refl

-- This model covers ordered, bounded emission. Native tests exercise the
-- checked arena, name assignment, textual encoding, and exact output limits.
