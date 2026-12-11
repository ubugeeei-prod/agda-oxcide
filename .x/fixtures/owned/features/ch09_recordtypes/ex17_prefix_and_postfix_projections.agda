-- feature: recordtypes/decomposing record values
-- expect: accept
module ch09_recordtypes.ex17_prefix_and_postfix_projections where

-- A projection can be applied like a function or written postfix after a
-- dot.

open import Agda.Builtin.Nat

record Pair (A B : Set) : Set where
  field
    fst : A
    snd : B

sum-prefix : Pair Nat Nat → Nat
sum-prefix p = Pair.fst p + Pair.snd p

sum-postfix : Pair Nat Nat → Nat
sum-postfix p = p .Pair.fst + p .Pair.snd
