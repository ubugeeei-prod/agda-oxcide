-- feature: implicit_arguments/unsolved implicit arguments
-- expect: reject
-- agda-error: Unsolved metas at the following locations:
module ch05_implicit_arguments.ex17_reject_unsolved_implicit where

-- Implicit arguments are not guaranteed to be solvable. `size` never
-- mentions `A` in its result, so nothing determines it.

open import Agda.Builtin.Nat

size : {A : Set} → Nat
size = 0

n : Nat
n = size
