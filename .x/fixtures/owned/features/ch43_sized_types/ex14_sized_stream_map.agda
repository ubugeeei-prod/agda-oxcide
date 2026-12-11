{-# OPTIONS --sized-types #-}
-- feature: sized-types/coinduction
-- expect: accept
module ch43_sized_types.ex14_sized_stream_map where

-- `map` preserves the size of a stream, so a corecursive call may appear
-- under `map` and still be productive.

open import Agda.Builtin.Size
open import Agda.Builtin.Nat

record Stream (i : Size) (A : Set) : Set where
  coinductive
  field
    hd : A
    tl : {j : Size< i} → Stream j A

open Stream

map : {i : Size} {A B : Set} → (A → B) → Stream i A → Stream i B
hd (map f s) = f (hd s)
tl (map f s) = map f (tl s)

naturals : {i : Size} → Stream i Nat
hd naturals = zero
tl naturals = map suc naturals
