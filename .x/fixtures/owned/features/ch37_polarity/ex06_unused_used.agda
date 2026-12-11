{-# OPTIONS --polarity #-}
-- feature: polarity/annotations
-- expect: reject
-- agda-error: [VariableIsOfUnusablePolarity]
-- An unused variable may not appear at all.
module ch37_polarity.ex06_unused_used where

bad : @unused Set → Set
bad A = A
