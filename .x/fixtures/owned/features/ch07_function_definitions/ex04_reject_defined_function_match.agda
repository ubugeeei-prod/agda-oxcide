-- feature: function_definitions/general form
-- expect: reject
-- agda-error: Could not parse the left-hand side half (n + n)
module ch07_function_definitions.ex04_reject_defined_function_match where

-- Patterns consist only of constructors and variables; a defined function
-- such as `_+_` cannot be matched on.

open import Agda.Builtin.Nat

half : Nat → Nat
half (n + n) = n
