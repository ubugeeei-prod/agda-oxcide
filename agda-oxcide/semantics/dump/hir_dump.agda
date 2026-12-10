{-# OPTIONS --safe --without-K #-}

module hir_dump where

open import Agda.Builtin.Bool using (Bool; false; true)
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

data Precedence : Set where
  arrow application projection : Precedence

group : (outside own : Precedence) → Bool
group arrow own = false
group application arrow = true
group application application = false
group application projection = false
group projection arrow = true
group projection application = true
group projection projection = false

arrow-operand-is-grouped : group application arrow ≡ true
arrow-operand-is-grouped = refl

arrow-body-admits-arrow : group arrow arrow ≡ false
arrow-body-admits-arrow = refl

application-admits-left-application : group application application ≡ false
application-admits-left-application = refl

right-application-is-grouped : group projection application ≡ true
right-application-is-grouped = refl

-- This model covers ordered, bounded emission. Native tests exercise the
-- checked arena, name assignment, textual encoding, and exact output limits.
-- The precedence table models grouping decisions before text emission.
