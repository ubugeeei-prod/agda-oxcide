-- feature: function_definitions/general form
-- expect: accept
module ch07_function_definitions.ex03_top_to_bottom_matching where

-- Clauses are tried from top to bottom; the first one whose patterns
-- match is used, even when a later clause also matches.

open import Agda.Builtin.Equality
open import Agda.Builtin.Nat

classify : Nat → Nat
classify zero = 100
classify n    = 200

at-zero : classify 0 ≡ 100
at-zero = refl

at-five : classify 5 ≡ 200
at-five = refl
