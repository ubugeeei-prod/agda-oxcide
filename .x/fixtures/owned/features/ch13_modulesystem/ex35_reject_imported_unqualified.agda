-- feature: module_system/splitting_programs_over_files
-- expect: reject
-- agda-error: Not in scope
module ch13_modulesystem.ex35_reject_imported_unqualified where

-- A plain `import` does not open the module, so `answer` has no short name.

import ch13_modulesystem.ex33_exported_definitions

open import Agda.Builtin.Nat

copy : Nat
copy = answer
