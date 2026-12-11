-- feature: copatterns/records
-- expect: accept
-- With eta-equality, a copattern definition equals the corresponding
-- record expression definitionally.
module ch24_copatterns.ex14_eta_tuple_expression where

open import Agda.Builtin.Nat
open import Agda.Builtin.Equality

record Pair : Set where
  constructor _,_
  field
    fst snd : Nat

open Pair

swap : Pair → Pair
fst (swap p) = snd p
snd (swap p) = fst p

swap-is : (p : Pair) → swap p ≡ (snd p , fst p)
swap-is p = refl
