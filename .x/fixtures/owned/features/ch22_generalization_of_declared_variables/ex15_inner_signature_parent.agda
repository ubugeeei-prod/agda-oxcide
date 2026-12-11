-- feature: generalization_of_declared_variables/placement_of_generalized_bindings
-- expect: accept
module ch22_generalization_of_declared_variables.ex15_inner_signature_parent where

-- Signatures inside other signatures, such as the domain of a dependent
-- function, are not generalized on their own; their variables are
-- generalized in the enclosing signature.

open import Agda.Builtin.Nat

variable
  A : Set

applyTwice : (f : A → A) → A → A
applyTwice f x = f (f x)

-- A is bound once, at the front of applyTwice's type.
four : Nat
four = applyTwice {Nat} suc 2
