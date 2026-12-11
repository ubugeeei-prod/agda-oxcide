{-# OPTIONS --polarity #-}
-- feature: polarity/annotations
-- expect: reject
-- agda-error: [VariableIsOfUnusablePolarity]
-- A strictly positive variable may not appear in the domain of a function
-- type.
module ch37_polarity.ex03_strictly_positive_domain where

data ⊥ : Set where

Not : @++ Set → Set
Not A = A → ⊥
