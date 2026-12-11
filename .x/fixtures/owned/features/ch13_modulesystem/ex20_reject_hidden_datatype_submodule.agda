-- feature: module_system/name_modifiers
-- expect: reject
-- agda-error: Not in scope
module ch13_modulesystem.ex20_reject_hidden_datatype_submodule where

-- `hiding (module D)` keeps the type `D` but drops its module, so `D.c`
-- has no meaning.

module A where
  data D : Set where
    c : D

open A hiding (module D)

value : D
value = D.c
