{-# OPTIONS --hidden-argument-puns #-}
-- feature: syntactic_sugar/hidden_argument_puns
-- expect: reject
-- agda-error: Unexpected implicit argument
module ch16_syntactic_sugar.ex26_reject_pun_unknown_label where

-- A pun requires an argument with the supplied name in the expected
-- telescope. An explicit pattern name can bind a fresh variable instead.

open import Agda.Builtin.Nat

bad : {first second : Nat} → Nat
bad {other} = other
