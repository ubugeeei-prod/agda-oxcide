-- feature: copatterns/scope
-- expect: accept
module ch24_copatterns.ex16_copies_of_one_projection where

-- Applying modules copies a projection again and again. Every copy that
-- still waits for its record value stands for the original projection, so
-- opening several of them leaves the name unambiguous.

open import Agda.Builtin.Nat

module Base (X : Set) where
  record Box (A : Set) : Set where
    field from : A

module Wrapped (X : Set) where
  open Base X

  carrier : Set
  carrier = X

  module Fields where
    open Box public

module _ (X : Set) where
  open Wrapped X using (module Fields)
  open Base X
  open Fields
  open Box

  get : Box Nat → Nat
  get b = from b
