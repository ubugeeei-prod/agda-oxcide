-- feature: module_system/anonymous_modules
-- expect: accept
module ch13_modulesystem.ex31_anonymous_modules where

-- `module _ (A : Set) where` shares the parameter `A` between definitions
-- and is opened immediately, so its definitions take `A` explicitly.

open import Agda.Builtin.Nat
open import Agda.Builtin.Equality

module _ (A : Set) where
  identity : A → A
  identity x = x

  constant : A → A → A
  constant x _ = x

seven : identity Nat 7 ≡ 7
seven = refl

first : constant Nat 1 2 ≡ 1
first = refl
