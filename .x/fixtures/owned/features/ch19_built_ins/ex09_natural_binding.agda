-- feature: built_ins/natural_numbers
-- expect: accept
module ch19_built_ins.ex09_natural_binding where

-- `NATURAL` accepts any names and either constructor order, provided the
-- shape matches; it enables literals, and constructors bind automatically.

data ℕ : Set where
  1+ : ℕ → ℕ
  ∅  : ℕ

{-# BUILTIN NATURAL ℕ #-}

data _≡_ {A : Set} (x : A) : A → Set where
  refl : x ≡ x

infix 4 _≡_

two : 2 ≡ 1+ (1+ ∅)
two = refl
