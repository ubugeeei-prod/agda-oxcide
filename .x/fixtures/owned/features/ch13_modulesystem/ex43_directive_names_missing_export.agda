-- feature: module_system/import_directives
-- expect: accept
module ch13_modulesystem.ex43_directive_names_missing_export where

-- A directive that names something the module does not export only draws
-- the ModuleDoesntExport warning; the name is dropped and the rest of the
-- directive applies.

open import Agda.Builtin.Nat using (Nat; zero; missing) renaming (suc to succ)

one : Nat
one = succ zero
