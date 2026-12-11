{-# OPTIONS --polarity #-}
-- feature: polarity/positivity_checking
-- expect: reject
-- agda-error: [NotStrictlyPositive]
-- note: Without the annotation, `F` may use its argument negatively, and
-- note: `Mu (λ A → A → ⊥)` would yield ⊥; the positivity checker rejects it.
module ch37_polarity.ex09_fixpoint_unannotated where

data Mu (F : Set → Set) : Set where
  fix : F (Mu F) → Mu F
