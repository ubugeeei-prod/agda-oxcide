-- feature: letandwhere/more examples
-- expect: accept
-- note: adapted from the Agda user manual (let-and-where.lagda.rst), MIT license
-- note: Copyright (c) 2005-2025 remains with the authors.
module ch10_letandwhere.ex22_several_local_definitions where

-- A let or a where-block may hold several definitions; a where-block may
-- also hold recursive, pattern-matching ones.

open import Agda.Builtin.Nat

i : Nat → Nat
i n = let add2 : Nat
          add2 = suc (suc n)
          twice : Nat → Nat
          twice m = m * m
      in  twice add2

fibfact : Nat → Nat
fibfact n = fib n + fact n
  where fib : Nat → Nat
        fib zero          = suc zero
        fib (suc zero)    = suc zero
        fib (suc (suc n)) = fib (suc n) + fib n
        fact : Nat → Nat
        fact zero    = suc zero
        fact (suc n) = suc n * fact n
