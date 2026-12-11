-- feature: instance_arguments/overlap
-- expect: reject
-- agda-error: [UnsolvedConstraints]
-- Candidates of the same specificity stay ambiguous even when both are
-- marked OVERLAPS.
-- note: adapted from the Agda user manual (instance-arguments), MIT license
module ch38_instancearguments.ex16_same_specificity where

open import Agda.Builtin.Int

it : {A : Set} → {{A}} → A
it {{x}} = x

postulate
  C : Set → Set → Set
  instance
    CIa : ∀ {a} → C Int a
    CaI : ∀ {a} → C a Int

{-# OVERLAPS CIa CaI #-}

pick : C Int Int
pick = it
