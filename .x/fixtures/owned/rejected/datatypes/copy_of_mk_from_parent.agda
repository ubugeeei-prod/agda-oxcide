-- Pinned Agda 2.8.0 rejects this module with [UnequalTerms].
-- P.M passes on mk from the datatype of P around it. Applying P.M copies
-- mk with the argument for the parameter of P, so A.mk builds a P.T 1.

module copy_of_mk_from_parent where
open import Agda.Builtin.Nat using (Nat)

module P (n : Nat) where
  data T : Set where
    mk : T
  module M (m : Nat) where
    open T public
    k : Nat
    k = m

module A = P.M 1 5

u : P.T 3
u = A.mk
