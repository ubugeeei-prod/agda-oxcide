-- feature: module_system/name_modifiers
-- expect: accept
module ch13_modulesystem.ex12_hidden_names where

-- `hiding (x)` introduces every name except `x`, so a local `x` does not
-- clash with the opened one.

open import Agda.Builtin.Nat

module A where
  x y : Nat
  x = 1
  y = 2

open A hiding (x)

x : Nat
x = y
