-- Pinned Agda 2.8.0 rejects this module with [SplitError.UnificationStuck].

module sealed_injective where

open import Agda.Builtin.Equality
open import Agda.Builtin.Nat

opaque
  const : Nat → Nat
  const _ = 0

-- Two sealed applications are equal by conversion only when their arguments
-- are, yet the unifier must not invert a sealed function: const 1 ≡ const 0
-- holds where const unfolds.
invert : (n : Nat) → const n ≡ const 0 → n ≡ 0
invert n refl = refl

opaque
  unfolding const

  collapse : const 1 ≡ const 0
  collapse = refl

one-is-zero : 1 ≡ 0
one-is-zero = invert 1 collapse
