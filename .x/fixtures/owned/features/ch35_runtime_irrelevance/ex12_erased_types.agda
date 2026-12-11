{-# OPTIONS --erasure #-}
-- feature: runtime_irrelevance/erased_types
-- expect: accept
-- Data and record types may be erased by writing `@0` after the keyword,
-- also in separate declarations and interleaved blocks.
-- note: adapted from the Agda user manual (runtime-irrelevance), MIT license
module ch35_runtime_irrelevance.ex12_erased_types where

data @0 D₁ : Set where
  c : D₁

data @0 D₂ : Set
data D₂ where
  c : D₁ → D₂

interleaved mutual
  data @0 D₃ : Set where
  data D₃ where
    c : D₃

record @0 R₁ : Set where
  field
    x : D₁

record @0 R₂ : Set
record R₂ where
  field
    x : R₁
