-- feature: module_system/name_modifiers
-- expect: accept
module ch13_modulesystem.ex19_datatype_object_or_submodule where

-- A data type is both an object and a module. `using (module D)` takes only
-- the module; `using (D) hiding (module D)` takes only the type.

module A where
  data D : Set where
    c : D

module OnlyModule where
  open A using (module D)

  value : A.D
  value = D.c

module OnlyObject where
  open A using (D) hiding (module D)

  value : D
  value = A.c
