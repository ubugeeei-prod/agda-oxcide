-- Pinned Agda 2.8.0 rejects this module with [UnsolvedConstraints].

module unfolded_instances where

open import Agda.Builtin.Nat
open import seals.sealed

data T : Nat → Set where
  this that : (n : Nat) → T n

instance
  two : T 2
  two = this 2

  mine : T hidden
  mine = that hidden

get : {n : Nat} → {{T n}} → T n
get {{t}} = t

-- Outside the block only two fits T 2. Where hidden unfolds, mine fits too,
-- and the search is ambiguous.
opaque
  unfolding hidden

  picked : T 2
  picked = get
