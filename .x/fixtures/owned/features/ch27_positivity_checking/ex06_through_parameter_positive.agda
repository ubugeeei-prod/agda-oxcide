-- feature: positivity_checking/through_parameters
-- expect: accept
-- A type may occur as the argument of a strictly positive type former,
-- such as the element type of a list (a rose tree).
module ch27_positivity_checking.ex06_through_parameter_positive where

open import Agda.Builtin.List
open import Agda.Builtin.Nat

data Rose : Set where
  node : Nat → List Rose → Rose

record Box (A : Set) : Set where
  field unbox : A

data Boxed : Set where
  stop : Boxed
  more : Box Boxed → Boxed
