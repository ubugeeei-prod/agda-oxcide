{-# OPTIONS --prop #-}
-- feature: prop/squash
-- expect: reject
-- agda-error: Cannot split on datatype in Prop unless target is in Prop
-- note: Recovering the element from a squash would make all elements of
-- note: any type equal (they are equal as squashed proofs).
module ch31_prop.ex14_unsquash where

open import Agda.Builtin.Nat

data Squash (A : Set) : Prop where
  squash : A → Squash A

unsquash : Squash Nat → Nat
unsquash (squash n) = n
