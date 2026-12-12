-- feature: module_system/parameterised_modules
-- expect: reject
-- agda-error: The module Parent is not parameterized
module ch13_modulesystem.ex51_reject_child_scope_argument where

-- Parameters of a nested module belong to that module's telescope.

open import Agda.Builtin.Nat

module Parent where
  module Child (n : Nat) where
    value : Nat
    value = n

module Bad = Parent 1
