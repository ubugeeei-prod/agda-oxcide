-- feature: mutualrecursion/old-style mutual blocks
-- expect: accept
-- note: adapted from the Agda user manual (mutual-recursion.lagda.rst), MIT license
-- note: Copyright (c) 2005-2025 remains with the authors.
module ch11_mutualrecursion.ex13_oldstyle_mutualblock_universe where

-- The universe example in a `mutual` block: Agda moves the declarations
-- before the definitions.

open import Agda.Builtin.Nat

mutual
  data TypeCode : Set where
    nat : TypeCode
    pi  : (a : TypeCode) (b : Interpretation a → TypeCode) → TypeCode

  Interpretation : TypeCode → Set
  Interpretation nat      = Nat
  Interpretation (pi a b) = (x : Interpretation a) → Interpretation (b x)
