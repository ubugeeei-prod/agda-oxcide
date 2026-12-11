-- feature: letandwhere/let-expressions
-- expect: reject
-- agda-error: Not a valid let binding
module ch10_letandwhere.ex03_reject_letbinding_datatype_match where

-- A let-bound function cannot be defined by matching on an inductive
-- datatype.

open import Agda.Builtin.Nat

f : Nat
f = let pred : Nat → Nat
        pred zero    = zero
        pred (suc m) = m
    in  pred 3
