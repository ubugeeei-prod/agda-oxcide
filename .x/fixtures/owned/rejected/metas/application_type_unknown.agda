-- Pinned Agda 2.8.0 rejects this module with [UnsolvedConstraints].
module application_type_unknown where

-- Agda postpones the application `p n` until the type of `p` is known, and
-- nothing determines it: `p n ≡ a` does not make `p` a function.

open import Agda.Builtin.Equality
open import Agda.Builtin.Nat

data P : Set where
  a b : P

f : ∀ (n : Nat) p → p n ≡ a → Nat
f n p e = n
