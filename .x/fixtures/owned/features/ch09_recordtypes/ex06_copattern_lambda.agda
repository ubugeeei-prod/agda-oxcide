-- feature: recordtypes/constructing record values
-- expect: accept
module ch09_recordtypes.ex06_copattern_lambda where

-- A pattern lambda can define a record with postfix copatterns only.

open import Agda.Builtin.Nat

record Pair (A B : Set) : Set where
  field
    fst : A
    snd : B

p78 : Pair Nat Nat
p78 = λ where
  .Pair.fst → 7
  .Pair.snd → 8
