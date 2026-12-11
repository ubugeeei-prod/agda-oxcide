{-# OPTIONS --hidden-argument-puns #-}
-- feature: syntactic_sugar/hidden_argument_puns
-- expect: reject
-- agda-error: A pun must not use the constructor zero
module ch16_syntactic_sugar.ex03_reject_pun_on_constructorname where

-- A pun must name a variable: `{zero}` refers to a constructor in scope,
-- so the pattern is rejected.

open import Agda.Builtin.Nat

isZero : {zero : Nat} → Nat
isZero {zero} = 0
