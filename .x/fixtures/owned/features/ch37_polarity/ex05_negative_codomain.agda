{-# OPTIONS --polarity #-}
-- feature: polarity/annotations
-- expect: reject
-- agda-error: [VariableIsOfUnusablePolarity]
-- A negative variable may only appear in an odd number of nested domains.
module ch37_polarity.ex05_negative_codomain where

open import Agda.Builtin.Nat

bad : @- Set → Set
bad A = Nat → A
