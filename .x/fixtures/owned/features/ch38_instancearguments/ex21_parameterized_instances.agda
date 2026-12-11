-- feature: instance_arguments/declaring
-- expect: accept
-- An instance declared in a parameterized module takes the module's
-- parameters: inside the module it is applied to them, and applying the
-- module copies it as an instance of the given argument. A hidden
-- parameter is found by the comparison with the goal.
module ch38_instancearguments.ex21_parameterized_instances where

open import Agda.Builtin.Nat
open import Agda.Builtin.List
open import Agda.Builtin.Equality

record Default (A : Set) : Set where
  field default : A
open Default {{...}}

module WithDefault (n : Nat) where
  instance
    defaultNat : Default Nat
    defaultNat = record { default = n }

  inside : default ≡ n
  inside = refl

module Three = WithDefault 3

three : default ≡ 3
three = refl

module _ {A : Set} {{_ : Default A}} where
  instance
    defaultList : Default (List A)
    defaultList = record { default = default ∷ [] }

list : default ≡ 3 ∷ []
list = refl
