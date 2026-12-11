-- feature: module_system/splitting_programs_over_files
-- expect: accept
module ch13_modulesystem.ex37_imported_alias where

-- `import M as M’` imports a module under a different, shorter name, for
-- example when its own name would clash with a local module.

import ch13_modulesystem.ex33_exported_definitions as Exported

open import Agda.Builtin.Nat
open import Agda.Builtin.Equality

module ch13_modulesystem where
  postulate unrelated : Set

viaAlias : Exported.answer ≡ 42
viaAlias = refl
