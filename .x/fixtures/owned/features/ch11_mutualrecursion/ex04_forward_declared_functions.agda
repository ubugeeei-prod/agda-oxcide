-- feature: mutualrecursion/forward declaration
-- expect: accept
module ch11_mutualrecursion.ex04_forward_declared_functions where

-- Placing all signatures before the definitions makes the functions
-- mutually recursive; the block's span is inferred. A later signature may
-- mention an earlier function, and other declarations such as postulates
-- may sit in between.

open import Agda.Builtin.Equality
open import Agda.Builtin.Nat

half : Nat → Nat
half-spec : (n : Nat) → half (n + n) ≡ n

half zero          = zero
half (suc zero)    = zero
half (suc (suc n)) = suc (half n)

postulate
  half-spec′ : (n : Nat) → half (n + n) ≡ n

half-spec n = half-spec′ n
