-- feature: letandwhere/let-expressions
-- expect: accept
module ch10_letandwhere.ex05_sequential_letbindings where

-- Earlier let bindings are in scope in later ones, and signatures can be
-- left out when Agda can infer them.

open import Agda.Builtin.Nat

total : Nat
total = let a = 2
            b : Nat
            b = a + a
            c = b * a
        in  a + b + c
