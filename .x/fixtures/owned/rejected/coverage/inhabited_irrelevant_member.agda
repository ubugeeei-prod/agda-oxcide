-- Pinned Agda 2.8.0 rejects this module with [ShouldBeEmpty].

module inhabited_irrelevant_member where
open import Agda.Builtin.Nat using (zero; suc; _+_; _*_) renaming (Nat to ℕ)
open import Agda.Builtin.Equality using (_≡_; refl)
data ⊥ : Set where

record ⊤ : Set where
data _≤_ : ℕ → ℕ → Set where
  z≤n : ∀ {n} → zero ≤ n
  s≤s : ∀ {m n} → m ≤ n → suc m ≤ suc n
IsSuc : ℕ → Set
IsSuc zero = ⊥
IsSuc (suc _) = ⊤
record NonZero (n : ℕ) : Set where
  field nonZero : IsSuc n
record Small : Set where
  constructor small
  field
    {d} : ℕ
    .{{nz}} : NonZero d
    le : d ≤ 1

wrong : Small → ⊥
wrong (small {{()}} (s≤s z≤n))
