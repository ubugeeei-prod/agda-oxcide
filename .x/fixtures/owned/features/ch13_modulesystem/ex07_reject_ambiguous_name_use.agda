-- feature: module_system/basics
-- expect: reject
-- agda-error: Ambiguous name x
module ch13_modulesystem.ex07_reject_ambiguous_name_use where

-- Using the short name `x` when two opened modules define it is an error.

open import Agda.Builtin.Nat

module Left where
  x : Nat
  x = 1

module Right where
  x : Nat
  x = 2

open Left
open Right

which : Nat
which = x
