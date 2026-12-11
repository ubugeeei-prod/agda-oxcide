-- feature: recordtypes/constructing record values
-- expect: accept
module ch09_recordtypes.ex03_recordexpression where

-- A record expression gives a value for every field.

open import Agda.Builtin.Nat

record Pair (A B : Set) : Set where
  field
    fst : A
    snd : B

p23 : Pair Nat Nat
p23 = record { fst = 2 ; snd = 3 }
