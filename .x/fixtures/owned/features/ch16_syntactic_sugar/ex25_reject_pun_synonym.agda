{-# OPTIONS --hidden-argument-puns #-}
-- feature: syntactic_sugar/hidden_argument_puns
-- expect: reject
-- agda-error: A pun must not use the pattern synonym empty
module ch16_syntactic_sugar.ex25_reject_pun_synonym where

-- An unqualified pun must introduce a variable, including when an
-- in-scope pattern synonym has the same spelling as the hidden argument.

open import Agda.Builtin.Nat

pattern empty = zero

bad : {empty : Nat} → Nat
bad {empty} = 0
