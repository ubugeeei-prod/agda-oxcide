-- feature: coverage_checking/unreachable_clauses
-- expect: accept
module ch25_coverage_checking.ex26_unreachable_clause where

-- A well-typed redundant clause is warned about. Only the preceding
-- clause computes, even if the redundant clause calls the function again.

open import Agda.Builtin.Equality
open import Agda.Builtin.Nat

first : Nat → Nat
first _ = 1
first zero = first zero

computes : first zero ≡ 1
computes = refl

clausal : Nat → Nat
clausal = λ where
  n → n
  zero → 2

earlier : clausal zero ≡ 0
earlier = refl
