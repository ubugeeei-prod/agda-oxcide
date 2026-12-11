-- feature: module_system/name_modifiers
-- expect: accept
module ch13_modulesystem.ex17_submodule_directives where

-- Submodules are selected with `module M` and renamed with
-- `module M to N`.

module A where
  module Inner where
    postulate y : Set
  module Other where
    postulate z : Set

open A using (module Inner) renaming (module Other to Renamed)

Y : Set
Y = Inner.y

Z : Set
Z = Renamed.z
