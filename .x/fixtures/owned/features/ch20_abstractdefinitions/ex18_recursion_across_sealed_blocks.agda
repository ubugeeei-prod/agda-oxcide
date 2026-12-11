-- feature: abstract_definitions/mutual
-- expect: accept
module ch20_abstractdefinitions.ex18_recursion_across_sealed_blocks where

-- A mutual block declares the signatures of the abstract and private blocks
-- inside it before any body, as it does its own: each definition may use one
-- that a later block declares.

open import Agda.Builtin.Nat

mutual
  abstract
    even : Nat → Nat
    even zero    = 1
    even (suc n) = odd n

  abstract
    odd : Nat → Nat
    odd zero    = 0
    odd (suc n) = even n

  private
    half : Nat → Nat
    half zero    = 0
    half (suc n) = third n

  third : Nat → Nat
  third zero    = 0
  third (suc n) = half n
