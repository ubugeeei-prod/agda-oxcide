-- feature: module_system/splitting_programs_over_files
-- expect: accept
module ch13_modulesystem.ex34_plain_imports where

-- `import M` brings module `M` into scope; its contents need qualification.

import ch13_modulesystem.ex33_exported_definitions

open import Agda.Builtin.Nat
open import Agda.Builtin.Equality

eightyFour : ch13_modulesystem.ex33_exported_definitions.double
               ch13_modulesystem.ex33_exported_definitions.answer ≡ 84
eightyFour = refl
