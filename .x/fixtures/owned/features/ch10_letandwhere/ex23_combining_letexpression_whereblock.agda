-- feature: letandwhere/more examples
-- expect: accept
-- note: adapted from the Agda user manual (let-and-where.lagda.rst), MIT license
-- note: Copyright (c) 2005-2025 remains with the authors.
module ch10_letandwhere.ex23_combining_letexpression_whereblock where

-- A let-expression in the body may use a function from the clause's
-- where-block.

open import Agda.Builtin.Nat

k : Nat → Nat
k n = let aux : Nat → Nat
          aux m = pred m + m
      in  aux (pred n)
  where pred : Nat → Nat
        pred zero    = zero
        pred (suc m) = m
