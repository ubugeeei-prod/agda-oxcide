-- feature: function_types/telescope shorthand
-- expect: accept
-- note: adapted from the Agda user manual (function-types.lagda.rst), MIT license
-- note: Copyright (c) 2005-2025 remains with the authors.
module ch03_function_types.ex07_omitted_arrows_and_shared_types where

-- Arrows between consecutive bindings may be omitted, and `(u : V) (v : V)`
-- may be shortened to `(u v : V)`. The three types below are equal.

open import Agda.Builtin.Equality
open import Agda.Builtin.Nat

postulate
  Vec : Set → Nat → Set

long : Set₁
long = (A : Set) → (n : Nat) → (u : Vec A n) → (v : Vec A n) → Vec A n

short : Set₁
short = (A : Set) (n : Nat) (u v : Vec A n) → Vec A n

same : long ≡ short
same = refl
