-- feature: module_system/basics
-- expect: accept
-- note: adapted from the Agda user manual (module-system), MIT license
module ch13_modulesystem.ex04_opening_submodule where

-- `open B` adds short names for B's definitions; the qualified names stay
-- available too.

open import Agda.Builtin.Nat
open import Agda.Builtin.Equality

module B where
  f : Nat → Nat
  f n = suc n

open B

ff : Nat → Nat
ff x = f (B.f x)

same : ff 0 ≡ 2
same = refl
