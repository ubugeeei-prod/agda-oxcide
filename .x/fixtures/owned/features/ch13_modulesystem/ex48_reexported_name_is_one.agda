-- feature: module_system/reexporting_names
-- expect: accept
module ch13_modulesystem.ex48_reexported_name_is_one where

-- A module reached both directly and through a public re-export is the
-- same module, so its name is not ambiguous.

module A where
  module N where
    x : Set₁
    x = Set

module B where
  open A public

open A
open B
open N

z : Set₁
z = x
