{-# OPTIONS --guardedness #-}
-- feature: pragmas/inline
-- expect: reject
-- agda-error: [TerminationIssue]
-- Without the pragma, the constructor application does not guard the call.
module ch41_pragmas.ex08_ctor_not_inlined where

open import Agda.Builtin.Nat

record Stream (A : Set) : Set where
  coinductive; constructor _∷_
  field head : A
        tail : Stream A

nats : Nat → Stream Nat
nats n = n ∷ nats (1 + n)
