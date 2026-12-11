-- Pinned Agda 2.8.0 rejects this module with [UnsolvedConstraints].
module application_type_unknown_closed where

-- The type of `p` depends on nothing, so a function type over a fresh
-- domain and codomain would be solved from `p n ≡ a`. Agda does not invent
-- one: the application waits for the type of `p`, which nothing determines.

open import Agda.Builtin.Equality
open import Agda.Builtin.Nat

data P : Set where
  a b : P

f : ∀ p (n : Nat) → p n ≡ a → Nat
f p n e = n
