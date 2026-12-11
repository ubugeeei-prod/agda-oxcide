-- feature: module_system/parameterised_modules
-- expect: accept
module ch13_modulesystem.ex26_implicit_parameters where

-- An implicit module parameter becomes an implicit argument of each
-- function defined in the module.

open import Agda.Builtin.Nat

module Identity {A : Set} where
  id : A → A
  id x = x

three : Nat
three = Identity.id 3

explicitlyGiven : Nat
explicitlyGiven = Identity.id {Nat} 3
