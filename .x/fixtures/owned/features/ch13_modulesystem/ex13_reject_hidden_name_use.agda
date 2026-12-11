-- feature: module_system/name_modifiers
-- expect: reject
-- agda-error: Not in scope
module ch13_modulesystem.ex13_reject_hidden_name_use where

-- A name listed in `hiding` gets no short name.

open import Agda.Builtin.Nat

module A where
  x y : Nat
  x = 1
  y = 2

open A hiding (x)

z : Nat
z = x
