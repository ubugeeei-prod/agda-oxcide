-- feature: module_system/name_modifiers
-- expect: accept
module ch13_modulesystem.ex10_selected_names where

-- `open A using (xs) renaming (ys to zs)` introduces exactly `xs` and `zs`,
-- where `zs` is a new name for `A.ys`.

open import Agda.Builtin.Nat
open import Agda.Builtin.Equality

module A where
  xs ys : Nat
  xs = 1
  ys = 2

open A using (xs) renaming (ys to zs)

renamed : zs ≡ A.ys
renamed = refl

kept : xs ≡ 1
kept = refl
