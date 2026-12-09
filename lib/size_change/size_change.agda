{-# OPTIONS --safe --without-K #-}

module size_change where

open import Agda.Builtin.Nat using (zero; suc) renaming (Nat to ℕ)
open import Agda.Builtin.Equality using (_≡_; refl)

data ⊥ : Set where

infix 3 ¬_

¬_ : Set → Set
¬ A = A → ⊥

------------------------------------------------------------------------
-- Comparisons

-- An argument of a call is unrelated to a parameter (⁇), not larger than
-- it (≤), or strictly smaller (<).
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

-- Two paths between the same pair keep the better comparison.
infixl 6 _⊔_

_⊔_ : Order → Order → Order
⁇ ⊔ o = o
≤ ⊔ ⁇ = ≤
≤ ⊔ ≤ = ≤
≤ ⊔ < = <
< ⊔ o = <

------------------------------------------------------------------------
-- Composition is a monoid with a zero

∘-identityˡ : ∀ o → ≤ ∘ o ≡ o
∘-identityˡ o = refl

∘-identityʳ : ∀ o → o ∘ ≤ ≡ o
∘-identityʳ ⁇ = refl
∘-identityʳ ≤ = refl
∘-identityʳ < = refl

∘-zeroˡ : ∀ o → ⁇ ∘ o ≡ ⁇
∘-zeroˡ o = refl

∘-zeroʳ : ∀ o → o ∘ ⁇ ≡ ⁇
∘-zeroʳ ⁇ = refl
∘-zeroʳ ≤ = refl
∘-zeroʳ < = refl

-- Closing a call graph under composition is well defined.
∘-assoc : ∀ a b c → (a ∘ b) ∘ c ≡ a ∘ (b ∘ c)
∘-assoc ⁇ b c = refl
∘-assoc ≤ b c = refl
∘-assoc < ⁇ c = refl
∘-assoc < ≤ c = refl
∘-assoc < < ⁇ = refl
∘-assoc < < ≤ = refl
∘-assoc < < < = refl

∘-comm : ∀ a b → a ∘ b ≡ b ∘ a
∘-comm ⁇ ⁇ = refl
∘-comm ⁇ ≤ = refl
∘-comm ⁇ < = refl
∘-comm ≤ ⁇ = refl
∘-comm ≤ ≤ = refl
∘-comm ≤ < = refl
∘-comm < ⁇ = refl
∘-comm < ≤ = refl
∘-comm < < = refl

------------------------------------------------------------------------
-- The better comparison is a semilattice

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

⊔-assoc : ∀ a b c → (a ⊔ b) ⊔ c ≡ a ⊔ (b ⊔ c)
⊔-assoc ⁇ b c = refl
⊔-assoc ≤ ⁇ c = refl
⊔-assoc ≤ ≤ ⁇ = refl
⊔-assoc ≤ ≤ ≤ = refl
⊔-assoc ≤ ≤ < = refl
⊔-assoc ≤ < c = refl
⊔-assoc < b c = refl

⊔-identityˡ : ∀ o → ⁇ ⊔ o ≡ o
⊔-identityˡ o = refl

-- Matrix composition takes the best path through every middle argument; it is
-- associative because composition distributes over the better comparison.
∘-distribˡ-⊔ : ∀ a b c → a ∘ (b ⊔ c) ≡ (a ∘ b) ⊔ (a ∘ c)
∘-distribˡ-⊔ ⁇ b c = refl
∘-distribˡ-⊔ ≤ b c = refl
∘-distribˡ-⊔ < ⁇ c = refl
∘-distribˡ-⊔ < ≤ ⁇ = refl
∘-distribˡ-⊔ < ≤ ≤ = refl
∘-distribˡ-⊔ < ≤ < = refl
∘-distribˡ-⊔ < < c = refl

------------------------------------------------------------------------
-- Iterating a loop

-- o ^ n follows the same call n times.
infixr 8 _^_

_^_ : Order → ℕ → Order
o ^ zero = ≤
o ^ suc n = o ∘ o ^ n

-- A loop that strictly decreases an argument decreases it every time around.
<-iterates : ∀ n → < ^ suc n ≡ <
<-iterates zero = refl
<-iterates (suc n) rewrite <-iterates n = refl

-- A loop that only preserves an argument never decreases it, however often
-- it runs. This is why an idempotent loop needs a strict decrease.
≤-iterates : ∀ n → ≤ ^ n ≡ ≤
≤-iterates zero = refl
≤-iterates (suc n) = ≤-iterates n

≤-never-decreases : ∀ n → ¬ (≤ ^ n ≡ <)
≤-never-decreases n p rewrite ≤-iterates n = ≤≢< p
  where
  ≤≢< : ¬ (≤ ≡ <)
  ≤≢< ()

-- An unknown comparison stays unknown.
⁇-iterates : ∀ n → ⁇ ^ suc n ≡ ⁇
⁇-iterates n = refl

-- Every comparison is idempotent, so a matrix that is idempotent as a whole
-- is the fixed point reached by iterating its loop.
∘-idem : ∀ o → o ∘ o ≡ o
∘-idem ⁇ = refl
∘-idem ≤ = refl
∘-idem < = refl

-- These laws are the algebra of call matrices. They do not prove the
-- size-change principle itself: that every infinite call sequence must contain
-- an infinitely decreasing thread relies on Ramsey's theorem and is assumed.
