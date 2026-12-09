{-# OPTIONS --safe --without-K #-}

module operators where

open import Agda.Builtin.Nat using (zero; suc; _+_; _*_) renaming (Nat to ℕ)
open import Agda.Builtin.List using (List; []; _∷_)
open import Agda.Builtin.Equality using (_≡_; refl)

private
  variable
    A B : Set

-- Set₁₂ spells a universe level in subscript digits. Reading the digits left
-- to right is a left fold: each digit multiplies what was read by ten.

foldl : (B → A → B) → B → List A → B
foldl f z [] = z
foldl f z (x ∷ xs) = foldl f (f z x) xs

infixl 5 _∷ʳ_

_∷ʳ_ : List A → A → List A
[] ∷ʳ x = x ∷ []
(y ∷ ys) ∷ʳ x = y ∷ (ys ∷ʳ x)

step : ℕ → ℕ → ℕ
step n d = 10 * n + d

value : List ℕ → ℕ
value = foldl step 0

-- Reading one more digit on the right is one more step.
foldl-∷ʳ : ∀ (f : B → A → B) z xs x → foldl f z (xs ∷ʳ x) ≡ f (foldl f z xs) x
foldl-∷ʳ f z [] x = refl
foldl-∷ʳ f z (y ∷ ys) x = foldl-∷ʳ f (f z y) ys x

value-∷ʳ : ∀ ds d → value (ds ∷ʳ d) ≡ 10 * value ds + d
value-∷ʳ ds d = foldl-∷ʳ step 0 ds d

_ : value (1 ∷ 2 ∷ []) ≡ 12
_ = refl

_ : value (0 ∷ 0 ∷ 7 ∷ []) ≡ 7
_ = refl

-- No digits spell level zero: Set is Set₀.
_ : value [] ≡ 0
_ = refl

-- Resolution of mixfix operators is specified in lib/mixfix; this covers the
-- numerals the elaborator reads from names.
