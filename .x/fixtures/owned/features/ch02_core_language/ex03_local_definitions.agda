-- feature: core_language/declarations
-- expect: accept
module ch02_core_language.ex03_local_definitions where

-- Local definitions are introduced by `let` expressions and `where` blocks.

open import Agda.Builtin.Nat

quadruple : Nat → Nat
quadruple n = let d = n + n in double d
  where
    double : Nat → Nat
    double m = m + m
