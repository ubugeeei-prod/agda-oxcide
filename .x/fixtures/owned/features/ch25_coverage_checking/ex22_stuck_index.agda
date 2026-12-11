-- feature: coverage_checking/unification
-- expect: reject
-- agda-error: [SplitError.UnificationStuck]
-- Splitting needs the indices to unify; `n + m` is a stuck function
-- application, so matching on `refl` against `zero` cannot proceed.
module ch25_coverage_checking.ex22_stuck_index where

open import Agda.Builtin.Nat
open import Agda.Builtin.Equality

plus-zero : (n m : Nat) → n + m ≡ zero → m ≡ zero
plus-zero n m refl = refl
