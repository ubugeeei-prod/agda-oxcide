-- feature: function_definitions/general form
-- expect: accept
-- note: The manual says variables must not repeat; Agda 2.8.0 accepts a repeat whose occurrences unification forces to be equal.
module ch07_function_definitions.ex05_forced_repeated_binder where

-- Matching `refl` forces both numbers to be equal, so Agda accepts the
-- same variable name for both of them.

open import Agda.Builtin.Equality
open import Agda.Builtin.Nat

same : (m n : Nat) → m ≡ n → Nat
same n n refl = n
