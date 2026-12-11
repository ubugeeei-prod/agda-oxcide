-- feature: module_system/module_application
-- expect: accept
module ch13_modulesystem.ex28_parameterised_application where

-- The general form `module M1 Δ = M2 terms modifiers`: the new module may
-- take its own parameters and filter or rename what it copies.

open import Agda.Builtin.Nat
open import Agda.Builtin.Equality

module Shift (offset : Nat) where
  shift : Nat → Nat
  shift n = n + offset

  unshifted : Nat
  unshifted = offset

module ShiftTwice (k : Nat) = Shift (k + k) using (shift) renaming (unshifted to base)

shiftedByFour : ShiftTwice.shift 2 1 ≡ 5
shiftedByFour = refl

baseIsDoubled : ShiftTwice.base 3 ≡ 6
baseIsDoubled = refl
