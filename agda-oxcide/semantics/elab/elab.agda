{-# OPTIONS --safe --without-K #-}

module elab where

open import Agda.Builtin.Equality using (_≡_; refl)

-- Termination checking compares each argument of a recursive call with each
-- parameter of the caller: unrelated (⁇), not larger (≤), or smaller (<).
data Order : Set where
  ⁇ ≤ < : Order

-- Following one call and then another composes their comparisons.
infixl 7 _∘_

_∘_ : Order → Order → Order
⁇ ∘ o = ⁇
≤ ∘ o = o
< ∘ ⁇ = ⁇
< ∘ ≤ = <
< ∘ < = <

-- Two paths between the same arguments keep the better comparison.
infixl 6 _⊔_

_⊔_ : Order → Order → Order
⁇ ⊔ o = o
≤ ⊔ ⁇ = ≤
≤ ⊔ ≤ = ≤
≤ ⊔ < = <
< ⊔ o = <

∘-identityˡ : ∀ o → ≤ ∘ o ≡ o
∘-identityˡ o = refl

∘-identityʳ : ∀ o → o ∘ ≤ ≡ o
∘-identityʳ ⁇ = refl
∘-identityʳ ≤ = refl
∘-identityʳ < = refl

∘-zeroʳ : ∀ o → o ∘ ⁇ ≡ ⁇
∘-zeroʳ ⁇ = refl
∘-zeroʳ ≤ = refl
∘-zeroʳ < = refl

-- Closing the call graph under composition is well defined.
∘-assoc : ∀ a b c → (a ∘ b) ∘ c ≡ a ∘ (b ∘ c)
∘-assoc ⁇ b c = refl
∘-assoc ≤ b c = refl
∘-assoc < ⁇ c = refl
∘-assoc < ≤ c = refl
∘-assoc < < ⁇ = refl
∘-assoc < < ≤ = refl
∘-assoc < < < = refl

-- A strict decrease survives any further related step, so a decreasing
-- argument of an idempotent loop decreases on every iteration.
<-absorbsʳ : ∀ o → < ∘ (≤ ⊔ o) ≡ <
<-absorbsʳ ⁇ = refl
<-absorbsʳ ≤ = refl
<-absorbsʳ < = refl

<-idempotent : < ∘ < ≡ <
<-idempotent = refl

⊔-idem : ∀ o → o ⊔ o ≡ o
⊔-idem ⁇ = refl
⊔-idem ≤ = refl
⊔-idem < = refl

⊔-comm : ∀ a b → a ⊔ b ≡ b ⊔ a
⊔-comm ⁇ ⁇ = refl
⊔-comm ⁇ ≤ = refl
⊔-comm ⁇ < = refl
⊔-comm ≤ ⁇ = refl
⊔-comm ≤ ≤ = refl
⊔-comm ≤ < = refl
⊔-comm < ⁇ = refl
⊔-comm < ≤ = refl
⊔-comm < < = refl

-- This is the algebra of call matrices only. It does not prove the
-- size-change principle, and it does not establish that the native
-- elaborator, coverage checker, or unifier are sound or complete for Agda.
