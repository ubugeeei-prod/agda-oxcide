-- feature: recordtypes/constructing record values
-- expect: accept
module ch09_recordtypes.ex05_postfix_copatterns where

-- Copatterns can also be written postfix, with a dot before the field.

open import Agda.Builtin.Nat

record Pair (A B : Set) : Set where
  field
    fst : A
    snd : B

p56 : Pair Nat Nat
p56 .Pair.fst = 5
p56 .Pair.snd = 6
