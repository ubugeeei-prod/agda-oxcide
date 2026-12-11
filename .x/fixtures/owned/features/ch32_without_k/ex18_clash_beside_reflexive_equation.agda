{-# OPTIONS --without-K #-}
-- feature: without_k/unification
-- expect: accept
module ch32_without_k.ex18_clash_beside_reflexive_equation where

-- Without K a reflexive equation cannot be deleted, but it does not stop
-- the unifier: a constructor clash in another equation still rules the
-- match out, whichever field holds it.

open import Agda.Builtin.Nat
open import Agda.Builtin.Equality

data Empty : Set where

record Pair : Set where
  constructor pair
  field
    fst snd : Nat

clash-first : ∀ n b → pair zero b ≡ pair (suc n) b → Empty
clash-first n b ()

clash-second : ∀ n b → pair b zero ≡ pair b (suc n) → Empty
clash-second n b ()
