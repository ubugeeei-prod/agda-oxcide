-- feature: coverage_checking/unification
-- expect: accept
-- `n ≡ suc n` has no solution (the occurs check fails on constructors),
-- so its absurd pattern is accepted.
module ch25_coverage_checking.ex20_cyclic_index where

open import Agda.Builtin.Nat
open import Agda.Builtin.Equality

data ⊥ : Set where

no-cycle : (n : Nat) → n ≡ suc n → ⊥
no-cycle n ()
