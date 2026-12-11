-- feature: generalization_of_declared_variables/importing_and_exporting_variables
-- expect: reject
-- agda-error: Not in scope
module ch22_generalization_of_declared_variables.ex20_reject_hidden_generalizable_name where

-- A private variable is not exported.

open import Agda.Builtin.Nat
open import ch22_generalization_of_declared_variables.ex18_exported_variables

data Vec (A : Set) : Nat → Set where
  []  : Vec A 0
  _∷_ : A → Vec A m → Vec A (suc m)
