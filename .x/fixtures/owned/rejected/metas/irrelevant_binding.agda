-- Pinned Agda 2.8.0 rejects this module with [UnsolvedMetaVariables].

module irrelevant_binding where

-- The unknown family F receives x only as an irrelevant argument, so a
-- solution may use x only irrelevantly. The required result P x uses x
-- relevantly, and pinned Agda 2.8.0 reports F as unsolved.

open import Agda.Builtin.Nat using (Nat)

postulate
  P : (n : Nat) → Set
  p : (n : Nat) → P n
  apply : {F : .(n : Nat) → Set} → ((x : Nat) → F x) → Nat

relevant : Nat
relevant = apply (λ x → p x)
