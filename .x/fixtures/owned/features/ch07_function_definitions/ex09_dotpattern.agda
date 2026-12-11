-- feature: function_definitions/dot patterns
-- expect: accept
-- note: adapted from the Agda user manual (function-definitions.lagda.rst), MIT license
-- note: Copyright (c) 2005-2025 remains with the authors.
module ch07_function_definitions.ex09_dotpattern where

-- A dot pattern `.t` records the only value an argument can have once the
-- other patterns are matched. Matching `sq m` forces `n` to be `m * m`.

open import Agda.Builtin.Nat

data Square : Nat → Set where
  sq : (m : Nat) → Square (m * m)

root : (n : Nat) → Square n → Nat
root .(m * m) (sq m) = m
