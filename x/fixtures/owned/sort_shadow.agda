{-# OPTIONS --safe --without-K #-}
module sort_shadow where

data Big : Set₁ where
  big : Big

choose : (A : Set₁) → Set₁
choose Set = Set

value : choose Big
value = big
