-- feature: mutualrecursion/interleaved mutual blocks
-- expect: reject
-- agda-error: Missing type signature for left hand side even zero
module ch11_mutualrecursion.ex03_reject_interleavedmutual_clause_first where

-- Inside an interleaved mutual block a function's signature must still
-- come before its clauses.

open import Agda.Builtin.Bool
open import Agda.Builtin.Nat

interleaved mutual
  even zero = true
  even : Nat → Bool
  even (suc n) = true
