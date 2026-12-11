-- feature: mutualrecursion/old-style mutual blocks
-- expect: accept
module ch11_mutualrecursion.ex12_oldstyle_mutualblock where

-- A `mutual` block lets each definition follow its own signature while
-- still referring to the later ones.

open import Agda.Builtin.Bool
open import Agda.Builtin.Nat

mutual
  even : Nat → Bool
  even zero    = true
  even (suc n) = odd n

  odd : Nat → Bool
  odd zero    = false
  odd (suc n) = even n
