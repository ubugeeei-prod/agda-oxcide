-- feature: recordtypes/constructing record values
-- expect: accept
module ch09_recordtypes.ex07_constructordirective where

-- The `constructor` directive names a constructor that takes the fields
-- in order.

open import Agda.Builtin.Nat

record Pair (A B : Set) : Set where
  constructor _,_
  field
    fst : A
    snd : B

p45 : Pair Nat Nat
p45 = 4 , 5
