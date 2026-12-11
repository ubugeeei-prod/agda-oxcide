-- feature: termination_checking/non_terminating_pragma
-- expect: reject
-- agda-error: [UnequalTerms]
-- A NON_TERMINATING definition does not unfold, so even its first clause
-- does not hold definitionally.
module ch26_termination_checking.ex15_non_terminating_no_unfold where

open import Agda.Builtin.Nat
open import Agda.Builtin.Equality

{-# NON_TERMINATING #-}
down : Nat → Nat
down zero    = zero
down (suc n) = down (suc n)

down-zero : down zero ≡ zero
down-zero = refl
