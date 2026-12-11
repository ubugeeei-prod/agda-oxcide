{-# OPTIONS --polarity #-}
-- feature: modalities/pure
-- expect: reject
-- agda-error: [TopLevelPolarity]
-- note: The manual describes `@unused B` in a module with `@unused A` as a
-- note: top-level `M.B : @mixed Set → Set`, but pinned Agda 2.8.0 does not
-- note: yet support polarity annotations on definitions.
-- note: adapted from the Agda user manual (modalities), MIT license
module ch36_modalities.ex07_pure_definition_unsupported where

module M (@unused A : Set) where
  @unused B : Set
  B = A

B′ : @mixed Set → Set
B′ = M.B
