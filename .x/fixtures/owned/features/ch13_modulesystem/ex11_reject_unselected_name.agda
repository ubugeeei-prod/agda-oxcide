-- feature: module_system/name_modifiers
-- expect: reject
-- agda-error: Not in scope
module ch13_modulesystem.ex11_reject_unselected_name where

-- After `using (xs)`, other names of `A` such as `ys` are not introduced.

open import Agda.Builtin.Nat

module A where
  xs ys : Nat
  xs = 1
  ys = 2

open A using (xs)

missing : Nat
missing = ys
