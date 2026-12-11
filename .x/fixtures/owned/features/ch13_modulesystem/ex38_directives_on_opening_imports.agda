-- feature: module_system/splitting_programs_over_files
-- expect: accept
module ch13_modulesystem.ex38_directives_on_opening_imports where

-- Modifiers on `open import` apply to the `open`, not the `import`: the
-- qualified name of an unselected definition remains available.

open import ch13_modulesystem.ex33_exported_definitions using (answer) renaming (double to twice)

open import Agda.Builtin.Nat
open import Agda.Builtin.Equality

selected : twice answer ≡ 84
selected = refl

qualified : ch13_modulesystem.ex33_exported_definitions.double 1 ≡ 2
qualified = refl
