{-# OPTIONS --safe --without-K #-}

module size_solver where

open import Agda.Builtin.Nat using (zero; suc) renaming (Nat to ℕ)
open import Agda.Builtin.Equality using (_≡_; refl)

------------------------------------------------------------------------
-- Comparisons on edges

-- An edge X --(R, n)--> Y of the constraint graph says X R Y + n. The
-- comparison part of following two edges is the stronger of the two.
data Cmp : Set where
  lt le : Cmp

_∘_ : Cmp → Cmp → Cmp
lt ∘ _ = lt
le ∘ c = c

∘-identityˡ : ∀ c → le ∘ c ≡ c
∘-identityˡ c = refl

∘-identityʳ : ∀ c → c ∘ le ≡ c
∘-identityʳ lt = refl
∘-identityʳ le = refl

∘-assoc : ∀ a b c → (a ∘ b) ∘ c ≡ a ∘ (b ∘ c)
∘-assoc lt b c = refl
∘-assoc le b c = refl

∘-comm : ∀ a b → a ∘ b ≡ b ∘ a
∘-comm lt lt = refl
∘-comm lt le = refl
∘-comm le lt = refl
∘-comm le le = refl

------------------------------------------------------------------------
-- Weights

-- A strict edge of offset n + 1 carries the same bound as a non-strict
-- edge of offset n: X < Y + n + 1 holds exactly when X ≤ Y + n. The solver
-- compares labels by this weight, so the two forms are interchangeable.
weight : Cmp → ℕ → ℕ
weight lt (suc n) = n
weight lt zero = zero
weight le n = n

strict-is-predecessor : ∀ n → weight lt (suc n) ≡ weight le n
strict-is-predecessor n = refl
