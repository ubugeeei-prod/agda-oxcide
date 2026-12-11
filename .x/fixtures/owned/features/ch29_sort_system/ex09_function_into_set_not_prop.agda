{-# OPTIONS --prop #-}
-- feature: sort_system/funsort
-- expect: reject
-- agda-error: Set != Prop
-- A function from a proposition into a Set is a Set, not a Prop.
module ch29_sort_system.ex09_function_into_set_not_prop where

open import Agda.Builtin.Nat

data ⊥ : Prop where

not-prop : Prop
not-prop = ⊥ → Nat
