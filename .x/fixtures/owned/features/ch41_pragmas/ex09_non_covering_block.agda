-- feature: pragmas/non_covering
-- expect: accept
-- NON_COVERING may precede a block of mutually defined partial functions.
module ch41_pragmas.ex09_non_covering_block where

open import Agda.Builtin.Bool
open import Agda.Builtin.Nat

{-# NON_COVERING #-}
mutual
  even : Nat → Bool
  even zero          = true
  even (suc (suc n)) = odd (suc n)

  odd : Nat → Bool
  odd (suc n) = even n
