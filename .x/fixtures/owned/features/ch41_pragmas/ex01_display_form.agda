-- feature: pragmas/display
-- expect: accept
-- DISPLAY declares how an application is printed; its sides are scope
-- checked but not type checked.
module ch41_pragmas.ex01_display_form where

open import Agda.Builtin.Nat

record Num (A : Set) : Set where
  field _+′_ : A → A → A

open Num {{...}}

natPlus : Nat → Nat → Nat
natPlus = _+_

instance
  NumNat : Num Nat
  NumNat = record { _+′_ = natPlus }

{-# DISPLAY natPlus a b = a +′ b #-}
