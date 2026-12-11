{-# OPTIONS --cohesion --flat-split #-}
-- feature: flat/flat-split
-- expect: accept
-- note: adapted from the Agda user manual (flat), MIT license
module ch48_flat.ex07_flat_split_sum where

-- With --flat-split, a crisp argument may be matched on. The fields of
-- the matched constructor become crisp too.

open import ch48_flat.ex01_flat_modality

data _⊎_ (A B : Set) : Set where
  inl : A → A ⊎ B
  inr : B → A ⊎ B

flatSum : {@♭ A B : Set} (@♭ x : A ⊎ B) → ♭ A ⊎ ♭ B
flatSum (inl x) = inl (con x)
flatSum (inr x) = inr (con x)
