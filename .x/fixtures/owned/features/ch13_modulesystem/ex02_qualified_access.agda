-- feature: module_system/basics
-- expect: accept
-- note: adapted from the Agda user manual (module-system), MIT license
module ch13_modulesystem.ex02_qualified_access where

-- Outside its defining module, a definition is reached by a qualified name.

open import Agda.Builtin.Nat

module B where
  f : Nat → Nat
  f n = suc n

ff : Nat → Nat
ff x = B.f (B.f x)
