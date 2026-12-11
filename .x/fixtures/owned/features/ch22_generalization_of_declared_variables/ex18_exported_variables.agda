-- feature: generalization_of_declared_variables/importing_and_exporting_variables
-- expect: accept
module ch22_generalization_of_declared_variables.ex18_exported_variables where

-- Variables are exported like other declarations unless private. The next
-- two cases import this module.

open import Agda.Builtin.Nat

variable
  n : Nat

private
  variable
    m : Nat
