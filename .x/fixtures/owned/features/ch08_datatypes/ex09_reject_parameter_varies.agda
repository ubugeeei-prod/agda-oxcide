-- feature: datatypes/parametrized datatypes
-- expect: reject
-- agda-error: Nat != A of type Set
module ch08_datatypes.ex09_reject_parameter_varies where

-- A parameter cannot vary between constructors: `numbers` targets
-- `List Nat` instead of `List A`.

open import Agda.Builtin.Nat

data List (A : Set) : Set where
  []      : List A
  numbers : Nat → List Nat
