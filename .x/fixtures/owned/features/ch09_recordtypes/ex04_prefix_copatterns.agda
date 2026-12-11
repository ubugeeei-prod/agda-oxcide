-- feature: recordtypes/constructing record values
-- expect: accept
module ch09_recordtypes.ex04_prefix_copatterns where

-- A named definition can give each field separately with prefix
-- copatterns.

open import Agda.Builtin.Nat

record Pair (A B : Set) : Set where
  field
    fst : A
    snd : B

p34 : Pair Nat Nat
Pair.fst p34 = 3
Pair.snd p34 = 4
