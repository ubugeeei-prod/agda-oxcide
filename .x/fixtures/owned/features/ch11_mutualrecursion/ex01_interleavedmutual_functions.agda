-- feature: mutualrecursion/interleaved mutual blocks
-- expect: accept
-- note: adapted from the Agda user manual (mutual-recursion.lagda.rst), MIT license
-- note: Copyright (c) 2005-2025 remains with the authors.
module ch11_mutualrecursion.ex01_interleavedmutual_functions where

-- In an `interleaved mutual` block the clauses of different functions may
-- be mixed, as long as each signature comes first.

open import Agda.Builtin.Bool
open import Agda.Builtin.Nat

interleaved mutual
  even : Nat → Bool
  odd  : Nat → Bool

  even zero = true
  odd  zero = false

  even (suc n) = odd n
  odd  (suc n) = even n
