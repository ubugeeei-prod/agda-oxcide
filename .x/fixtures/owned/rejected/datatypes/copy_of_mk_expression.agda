-- Pinned Agda 2.8.0 rejects this module with [UnequalTerms]: the copy of
-- mk that M 1 makes builds an M.T 1.

module copy_of_mk_expression where
open import Agda.Builtin.Nat using (Nat)

module M (n : Nat) where
  data T : Set where
    mk : T

open M 1 using (mk)

u : M.T 3
u = mk
