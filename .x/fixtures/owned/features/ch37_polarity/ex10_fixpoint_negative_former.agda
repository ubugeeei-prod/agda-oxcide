{-# OPTIONS --polarity #-}
-- feature: polarity/positivity_checking
-- expect: reject
-- agda-error: [UnequalPolarity]
-- note: A negative former cannot be passed to `Mu`: the false proof via
-- note: `Mu Not` fails because `Not` is not strictly positive.
module ch37_polarity.ex10_fixpoint_negative_former where

data ⊥ : Set where

data Mu (F : @++ Set → Set) : Set where
  fix : F (Mu F) → Mu F

Not : @mixed Set → Set
Not A = A → ⊥

Bad : Set
Bad = Mu Not
