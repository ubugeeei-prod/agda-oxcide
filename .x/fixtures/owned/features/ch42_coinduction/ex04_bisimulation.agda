{-# OPTIONS --guardedness #-}
-- feature: coinduction/coinductive-records
-- expect: accept
-- note: adapted from the Agda user manual (coinduction), MIT license
module ch42_coinduction.ex04_bisimulation where

-- Pointwise equality of streams is itself a coinductive record, and a
-- proof of bisimilarity is a corecursive definition by copatterns.

open import Agda.Builtin.Equality
open import ch42_coinduction.ex01_copattern_stream
open import ch42_coinduction.ex03_split_and_merge

record _≈_ {A : Set} (xs ys : Stream A) : Set where
  coinductive
  field
    hd-≡ : hd xs ≡ hd ys
    tl-≈ : tl xs ≈ tl ys

open _≈_

merge-split : {A : Set} (xs : Stream A) → merge (split xs) ≈ xs
hd-≡ (merge-split xs) = refl
tl-≈ (merge-split xs) = merge-split (tl xs)
