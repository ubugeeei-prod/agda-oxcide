-- feature: function_definitions/as-patterns
-- expect: accept
module ch07_function_definitions.ex17_aspattern_reduces where

-- An as-pattern name reduces to the value of the pattern it names.

open import Agda.Builtin.Equality
open import Agda.Builtin.Nat

keep : Nat → Nat
keep zero      = zero
keep n@(suc _) = n

kept : (m : Nat) → keep (suc m) ≡ suc m
kept m = refl
