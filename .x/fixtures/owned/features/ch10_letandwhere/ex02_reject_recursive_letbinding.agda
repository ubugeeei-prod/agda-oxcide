-- feature: letandwhere/let-expressions
-- expect: reject
-- agda-error: Not in scope:
module ch10_letandwhere.ex02_reject_recursive_letbinding where

-- A let-bound function must make sense as a lambda expression, so it
-- cannot call itself: its own name is not in scope in its clauses.

open import Agda.Builtin.Nat

f : Nat
f = let loop : Nat → Nat
        loop m = loop m
    in  loop zero
