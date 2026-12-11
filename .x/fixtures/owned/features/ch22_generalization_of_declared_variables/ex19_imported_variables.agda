-- feature: generalization_of_declared_variables/importing_and_exporting_variables
-- expect: accept
module ch22_generalization_of_declared_variables.ex19_imported_variables where

-- An imported variable is generalized just like a local one.

open import Agda.Builtin.Nat
open import ch22_generalization_of_declared_variables.ex18_exported_variables

data Vec (A : Set) : Nat → Set where
  []  : Vec A 0
  _∷_ : A → Vec A n → Vec A (suc n)
