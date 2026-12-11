-- Pinned Agda 2.8.0 rejects this module with [CantResolveOverloadedConstructorsTargetingSameDatatype].
-- Both copies of mk target M.T, so the name cannot be resolved.

module copy_of_mk_overload where
open import Agda.Builtin.Nat using (Nat)

module M (n : Nat) where
  data T : Set where
    mk : T

open M 1 using (mk)
open M 2 using (mk)

u : M.T 1
u = mk
