-- Pinned Agda 2.8.0 rejects this module with [UnequalTerms].
-- The copy of mk that P.M 4 5 makes matches values of P.T 4 only.

module copy_of_mk_from_parent_match where
open import Agda.Builtin.Nat using (Nat)

module P (n : Nat) where
  data T : Set where
    mk : T
  module M (m : Nat) where
    open T public using (mk)
    k : Nat
    k = m

open P.M 4 5 using (mk)

u : P.T 3 → Nat
u mk = 0
