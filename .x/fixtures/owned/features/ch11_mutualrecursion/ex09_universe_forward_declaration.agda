-- feature: mutualrecursion/forward declaration
-- expect: accept
-- note: adapted from the Agda user manual (mutual-recursion.lagda.rst), MIT license
-- note: Copyright (c) 2005-2025 remains with the authors.
module ch11_mutualrecursion.ex09_universe_forward_declaration where

-- A universe of type codes and their interpretation need each other: the
-- constructor `pi` mentions `Interpretation`.

open import Agda.Builtin.Nat

data TypeCode : Set
Interpretation : TypeCode → Set

data TypeCode where
  nat : TypeCode
  pi  : (a : TypeCode) (b : Interpretation a → TypeCode) → TypeCode

Interpretation nat      = Nat
Interpretation (pi a b) = (x : Interpretation a) → Interpretation (b x)
