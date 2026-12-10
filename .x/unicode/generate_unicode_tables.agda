{-# OPTIONS --safe --without-K #-}

module generate_unicode_tables where

open import Agda.Builtin.Nat using (zero; suc; _+_; _-_) renaming (Nat to ℕ)
open import Agda.Builtin.Equality using (_≡_; refl)

-- The generated delta encodes a case mapping as a nonnegative number by
-- adding the code-point limit to the target before subtracting the input.
encode : ℕ → ℕ → ℕ → ℕ
encode limit source target = (target + limit) - source

decode : ℕ → ℕ → ℕ → ℕ
decode limit source biased = (source + biased) - limit

undo-offset : ∀ n → n - n ≡ 0
undo-offset zero = refl
undo-offset (suc n) = undo-offset n

-- Subtraction followed by addition recovers the minuend when it consists
-- of the subtrahend followed by a nonnegative remainder.
subtract-prefix : ∀ prefix rest → (prefix + rest) - prefix ≡ rest
subtract-prefix zero rest = refl
subtract-prefix (suc prefix) rest = subtract-prefix prefix rest

-- Concrete checks for both signs of a case delta and an identity mapping.
upper-example : decode 1114112 963 (encode 1114112 963 931) ≡ 931
upper-example = refl

lower-example : decode 1114112 931 (encode 1114112 931 963) ≡ 963
lower-example = refl

identity-example : decode 1114112 65 (encode 1114112 65 65) ≡ 65
identity-example = refl
