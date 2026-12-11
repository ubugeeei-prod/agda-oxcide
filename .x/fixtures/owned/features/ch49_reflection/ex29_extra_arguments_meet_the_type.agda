-- feature: reflection/macros
-- expect: reject
-- agda-error: String != Nat
module ch49_reflection.ex29_extra_arguments_meet_the_type where

-- A macro applied to more arguments than its telescope takes is
-- `unquote` of its application applied to the rest, and that application
-- is checked against the expected type. The identity applied to a string
-- is not a natural number.

open import Agda.Builtin.List
open import Agda.Builtin.Nat
open import Agda.Builtin.Reflection
open import Agda.Builtin.String
open import Agda.Builtin.Unit

macro
  identity : Term → TC ⊤
  identity hole = unify hole (lam visible (abs "x" (var 0 [])))

three : Nat
three = identity 3

wrong : Nat
wrong = identity "three"
