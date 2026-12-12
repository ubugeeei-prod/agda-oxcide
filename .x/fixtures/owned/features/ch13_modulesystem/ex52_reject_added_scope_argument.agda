-- feature: module_system/parameterised_modules
-- expect: reject
-- agda-error: Nat != Bool
module ch13_modulesystem.ex52_reject_added_scope_argument where

-- A parameter that the alias declares comes before the target's parameters.

open import Agda.Builtin.Bool
open import Agda.Builtin.Nat

module Original (n : Nat) where
module Aliased (b : Bool) = Original
module Bad = Aliased 0
