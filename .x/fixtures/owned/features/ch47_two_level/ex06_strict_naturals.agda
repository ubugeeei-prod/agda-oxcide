{-# OPTIONS --two-level #-}
-- feature: two-level/elimination
-- expect: accept
-- note: adapted from the Agda user manual (two-level), MIT license
module ch47_two_level.ex06_strict_naturals where

-- Datatypes may be declared in `SSet`. Strict naturals map into the
-- inner naturals by recursion.

data ℕ : Set where
  zero : ℕ
  succ : ℕ → ℕ

data ℕˢ : SSet where
  zeroˢ : ℕˢ
  succˢ : ℕˢ → ℕˢ

toInner : ℕˢ → ℕ
toInner zeroˢ     = zero
toInner (succˢ n) = succ (toInner n)
