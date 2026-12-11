-- feature: module_system/parameterised_modules
-- expect: accept
module ch13_modulesystem.ex25_constructors_take_implicit_parameters where

-- Module parameters become data type parameters, so outside the module they
-- are explicit for the type but implicit for its constructors.

open import Agda.Builtin.Nat

module Boxes (A : Set) where
  data Box : Set where
    box : A → Box

  unbox : Box → A
  unbox (box a) = a

boxed : Boxes.Box Nat
boxed = Boxes.box 3

explicitParameter : Nat
explicitParameter = Boxes.unbox Nat boxed

implicitParameter : Boxes.Box Nat
implicitParameter = Boxes.box {Nat} 4
