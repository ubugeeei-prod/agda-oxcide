-- feature: module_system/splitting_programs_over_files
-- expect: reject
-- agda-error: Not in scope
module ch13_modulesystem.ex39_reject_imported_secret where

-- Private definitions of an imported file are not exported.

open import ch13_modulesystem.ex33_exported_definitions

open import Agda.Builtin.Nat

leaked : Nat
leaked = secret
