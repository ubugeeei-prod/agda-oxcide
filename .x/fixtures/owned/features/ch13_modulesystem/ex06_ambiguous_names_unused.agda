-- feature: module_system/basics
-- expect: accept
module ch13_modulesystem.ex06_ambiguous_names_unused where

-- Opening two modules that both define `x` is allowed: ambiguity is an
-- error only when the ambiguous short name is used.

open import Agda.Builtin.Nat

module Left where
  x : Nat
  x = 1

module Right where
  x : Nat
  x = 2

open Left
open Right

both : Nat
both = Left.x + Right.x
