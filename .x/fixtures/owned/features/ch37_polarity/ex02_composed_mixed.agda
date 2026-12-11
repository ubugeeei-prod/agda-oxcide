{-# OPTIONS --polarity #-}
-- feature: polarity/annotations
-- expect: reject
-- agda-error: [VariableIsOfUnusablePolarity]
-- Passing a strictly positive argument through a mixed position is not
-- strictly positive.
-- note: adapted from the Agda user manual (polarity), MIT license
module ch37_polarity.ex02_composed_mixed where

open import Agda.Builtin.Nat

strictly-positive : @++ Set → Set
strictly-positive A = Nat → A

mixed : @mixed Set → Set
mixed A = A → A

ex3 : @++ Set → Set
ex3 A = mixed (strictly-positive A)
