-- feature: module_system/splitting_programs_over_files
-- expect: accept
module ch13_modulesystem.ex36_opening_imports where

-- `open import M` is shorthand for `import M` followed by `open M`.

open import ch13_modulesystem.ex33_exported_definitions

open import Agda.Builtin.Nat
open import Agda.Builtin.Equality

eightyFour : double answer ≡ 84
eightyFour = refl
