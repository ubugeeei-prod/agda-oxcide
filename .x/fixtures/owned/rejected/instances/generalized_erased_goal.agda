-- Pinned Agda 2.8.0 rejects this module with [InstanceNoCandidate]:
-- No instance of type Ready m was found in scope.

module generalized_erased_goal where

-- The erased instance argument of [P m] is searched for after [m] is
-- generalized. Instance search never instantiates a generalizable
-- variable, so [ready] does not fit [Ready m].

open import Agda.Builtin.Nat renaming (Nat to ℕ)

record Ready (n : ℕ) : Set where

instance
  ready : {n : ℕ} → Ready (suc n)
  ready = record {}

P : (n : ℕ) → .{{Ready n}} → Set
P n = ℕ

variable m : ℕ

g : P m → ℕ
g _ = 0
