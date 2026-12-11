{-# OPTIONS --guardedness #-}
-- feature: sized-types/coinduction
-- expect: reject
-- agda-error: Termination checking failed for the following functions:
module ch43_sized_types.ex15_unsized_stream_map where

-- With guardedness alone, a corecursive call under `map` is not guarded:
-- nothing in the type of `map` says that it is productive.

open import Agda.Builtin.Nat

record Stream (A : Set) : Set where
  coinductive
  field
    hd : A
    tl : Stream A

open Stream

map : {A B : Set} → (A → B) → Stream A → Stream B
hd (map f s) = f (hd s)
tl (map f s) = map f (tl s)

naturals : Stream Nat
hd naturals = zero
tl naturals = map suc naturals
