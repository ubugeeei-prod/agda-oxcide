-- feature: module_system/basics
-- expect: accept
-- note: adapted from the Agda user manual (module-system), MIT license
module ch13_modulesystem.ex05_local_opening_clause where

-- `open` inside a `where` clause brings the short names into scope only for
-- that one definition.

open import Agda.Builtin.Nat

module B where
  f : Nat → Nat
  f n = suc n

ff₁ : Nat → Nat
ff₁ x = f (f x) where open B
