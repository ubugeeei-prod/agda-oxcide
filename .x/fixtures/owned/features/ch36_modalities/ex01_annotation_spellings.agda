{-# OPTIONS --erasure #-}
-- feature: modalities/annotations
-- expect: accept
-- Modalities annotate function domains: `@irr`/`@irrelevant`, `@shirr`/
-- `@shape-irrelevant`, `@relevant`, `@0`/`@erased` and `@ω`.
module ch36_modalities.ex01_annotation_spellings where

open import Agda.Builtin.Nat

postulate
  irr₁   : @irr Nat → Nat
  irr₂   : @irrelevant Nat → Nat
  shirr₁ : @shirr Nat → Nat
  shirr₂ : @shape-irrelevant Nat → Nat
  rel    : @relevant Nat → Nat
  erased : @0 Nat → Nat
  erase₂ : @erased Nat → Nat
  plenty : @ω Nat → Nat
