-- feature: module_system/parameterised_modules
-- expect: reject
-- agda-error: Bool !=< Nat
module ch13_modulesystem.ex50_reject_empty_scope_argument where

-- Even though the copied submodule exports no definitions, its argument
-- still has the dependent type fixed by applying the parent.

open import Agda.Builtin.Bool
open import Agda.Builtin.Nat

module Parent (A : Set) where
  module Child (x : A) where

module WithNat = Parent Nat
module Bad = WithNat.Child true
