-- Pinned Agda 2.8.0 rejects this module with [NoParseForApplication].

module mixed_assoc where
open import Agda.Builtin.Nat using (zero; suc; _+_; _*_) renaming (Nat to ℕ)
open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.Equality using (_≡_; refl)
data ⊥ : Set where

_⊕_ : ℕ → ℕ → ℕ
x ⊕ y = x
infixl 6 _⊕_

_⊖_ : ℕ → ℕ → ℕ
x ⊖ y = y
infixr 6 _⊖_

v : ℕ
v = 1 ⊕ 2 ⊖ 3
