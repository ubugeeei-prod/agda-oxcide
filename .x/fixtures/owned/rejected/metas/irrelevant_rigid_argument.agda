-- Pinned Agda 2.8.0 rejects this module with [UnsolvedMetaVariables].

module irrelevant_rigid_argument where

-- The unknown family F is applied to x, n, and P x. Pruning drops x and
-- n because the result Nat mentions neither, but the argument of P is
-- irrelevant: any value may stand for x there, so x does not occur in
-- P x definitely rigidly and P x cannot be pruned. Pinned Agda 2.8.0
-- reports F and its constraint as unsolved.

open import Agda.Builtin.Nat using (Nat)

postulate
  P : .(n : Nat) → Set
  apply : {F : Set → Set} {X : Set} → F X → Nat

choose : (x : Nat) → Nat → Nat
choose x n = apply {X = P x} n
