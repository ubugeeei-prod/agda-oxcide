-- feature: recordtypes/record update
-- expect: reject
-- agda-error: Nat !=< Bool of type Set
module ch09_recordtypes.ex21_reject_update_changing_type where

-- An update cannot change the type of the record, including its
-- parameters.

open import Agda.Builtin.Bool
open import Agda.Builtin.Nat

record Pair (A B : Set) : Set where
  field
    fst : A
    snd : B

numbers : Pair Nat Nat
numbers = record { fst = 1 ; snd = 2 }

mixed : Pair Bool Nat
mixed = record numbers { fst = true }
