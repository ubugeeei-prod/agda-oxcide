{-# OPTIONS --guardedness #-}
-- feature: pragmas/inline
-- expect: accept
-- An INLINE coinductive constructor is translated to copatterns, so the
-- corecursive `nats` passes the termination check.
-- note: adapted from the Agda user manual (pragmas), MIT license
module ch41_pragmas.ex07_inline_ctor where

open import Agda.Builtin.Nat

record Stream (A : Set) : Set where
  coinductive; constructor _∷_
  field head : A
        tail : Stream A

open Stream

{-# INLINE _∷_ #-}

nats : Nat → Stream Nat
nats n = n ∷ nats (1 + n)
