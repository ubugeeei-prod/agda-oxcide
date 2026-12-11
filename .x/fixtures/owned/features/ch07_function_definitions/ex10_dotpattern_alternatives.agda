-- feature: function_definitions/dot patterns
-- expect: accept
-- note: adapted from the Agda user manual (function-definitions.lagda.rst), MIT license
-- note: Copyright (c) 2005-2025 remains with the authors.
module ch07_function_definitions.ex10_dotpattern_alternatives where

-- A dot pattern can always be replaced by `_` or by a fresh variable. A
-- variable then evaluates to the forced value in the body.

open import Agda.Builtin.Equality
open import Agda.Builtin.Nat

data Square : Nat → Set where
  sq : (m : Nat) → Square (m * m)

root₁ : (n : Nat) → Square n → Nat
root₁ _ (sq m) = m

root₂ : (n : Nat) → Square n → Nat
root₂ n (sq m) = m

forced : (n : Nat) → Square n → Nat
forced n (sq m) = n

forced-is-square : (m : Nat) → forced (m * m) (sq m) ≡ m * m
forced-is-square m = refl
