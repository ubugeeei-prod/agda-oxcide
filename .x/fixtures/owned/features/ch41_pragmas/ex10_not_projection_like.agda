-- feature: pragmas/not_projection_like
-- expect: accept
-- NOT_PROJECTION_LIKE turns off projection-likeness for one function,
-- after its definition.
-- note: adapted from the Agda user manual (pragmas), MIT license
module ch41_pragmas.ex10_not_projection_like where

open import Agda.Builtin.Bool
open import Agda.Builtin.Nat

record P (n : Nat) : Set where
  field the-bool : Bool

open P

get-bool-from-p : (n : Nat) ⦃ has-p : P n ⦄ → Bool
get-bool-from-p _ ⦃ p ⦄ = p .the-bool

{-# NOT_PROJECTION_LIKE get-bool-from-p #-}
