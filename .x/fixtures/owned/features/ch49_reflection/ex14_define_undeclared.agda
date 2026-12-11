-- feature: reflection/unquoting-declarations
-- expect: reject
-- agda-error: Missing type signatures for unquoteDef phantom
module ch49_reflection.ex14_define_undeclared where

-- `unquoteDef` only defines names that are already declared. A fresh name
-- needs `unquoteDecl`.

open import Agda.Builtin.Reflection
open import ch49_reflection.ex11_define_declared

unquoteDef phantom = defineIdentity phantom
