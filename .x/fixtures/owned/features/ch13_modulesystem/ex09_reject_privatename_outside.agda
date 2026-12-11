-- feature: module_system/private_definitions
-- expect: reject
-- agda-error: Not in scope
module ch13_modulesystem.ex09_reject_privatename_outside where

-- Outside module `A`, the private helper has no name, qualified or not.

open import Agda.Builtin.Nat

module A where
  private
    helper : Nat
    helper = 0

leak : Nat
leak = A.helper
