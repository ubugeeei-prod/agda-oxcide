-- feature: termination_checking/reduce_nonrecursive_clause
-- expect: accept
-- `f 5` does not match `f 3` and selects the catch-all clause.
module ch26_termination_checking.ex33_literal_selects_catch_all where

open import Agda.Builtin.Nat

f : Nat → Nat
f 3 = f 5
f _ = 0
