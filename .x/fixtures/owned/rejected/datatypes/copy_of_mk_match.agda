-- Pinned Agda 2.8.0 rejects this module with [UnequalTerms]: the copy A.mk
-- matches values of M.T 4 only.

module copy_of_mk_match where
open import Agda.Builtin.Nat using (Nat)

module M (n : Nat) where
  data T : Set where
    mk : T

module A = M 4

u : M.T 3 → Nat
u A.mk = 0
