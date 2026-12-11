{-# OPTIONS --polarity #-}
-- feature: polarity/annotations
-- expect: reject
-- agda-error: [VariableIsOfUnusablePolarity]
-- A positive variable may only appear in an even number of nested domains.
module ch37_polarity.ex04_positive_odd_domain where

open import Agda.Builtin.Nat

bad : @+ Set → Set
bad A = A → Nat
