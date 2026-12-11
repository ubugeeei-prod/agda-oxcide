-- feature: reflection/names
-- expect: reject
-- agda-error: when scope checking Nowhere
module ch49_reflection.ex02_name_out_of_scope where

-- The quoted name must be in scope.

open import Agda.Builtin.Reflection

missing : Name
missing = quote Nowhere
