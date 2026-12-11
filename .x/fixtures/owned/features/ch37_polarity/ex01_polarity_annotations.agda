{-# OPTIONS --polarity #-}
-- feature: polarity/annotations
-- expect: accept
-- Each polarity annotation allows the uses in its row of the table:
-- `@++`, `@+`, `@-`, `@mixed` and `@unused`, and they compose.
-- note: adapted from the Agda user manual (polarity), MIT license
module ch37_polarity.ex01_polarity_annotations where

open import Agda.Builtin.Nat

strictly-positive : @++ Set → Set
strictly-positive A = Nat → A

positive : @+ Set → Set
positive A = (A → Nat) → A

negative : @- Set → Set
negative A = A → Nat

mixed : @mixed Set → Set
mixed A = A → A

unused : @unused Set → Set
unused A = Nat

ex : @- Set → Set
ex A = negative (positive A)

ex2 : @mixed Set → Set
ex2 A = mixed (strictly-positive A)

ex3 : @++ Set → Set
ex3 A = unused (negative A)
