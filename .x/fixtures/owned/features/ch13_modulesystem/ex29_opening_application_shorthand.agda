-- feature: module_system/module_application
-- expect: accept
module ch13_modulesystem.ex29_opening_application_shorthand where

-- `open module M1 Δ = M2 terms mods` abbreviates the application followed by
-- `open M1`.

open import Agda.Builtin.Nat
open import Agda.Builtin.Equality

module Shift (offset : Nat) where
  shift : Nat → Nat
  shift n = n + offset

open module ShiftByTen = Shift 10 using (shift)

opened : shift 1 ≡ 11
opened = refl

stillQualified : ShiftByTen.shift 2 ≡ 12
stillQualified = refl
