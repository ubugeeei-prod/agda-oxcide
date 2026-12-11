-- feature: mixfix_operators/associativity
-- expect: accept
-- note: adapted from the Agda user manual (mixfix-operators), MIT license
module ch14_mixfix_operators.ex12_right_associative where

-- `infixr` groups a chain of the same operator to the right.

open import Agda.Builtin.Bool
open import Agda.Builtin.Equality

_⇒_ : Bool → Bool → Bool
true  ⇒ b = b
false ⇒ _ = true

infixr 20 _⇒_

p-right : {x y z : Bool} → x ⇒ y ⇒ z ≡ x ⇒ (y ⇒ z)
p-right = refl

e-right : false ⇒ true ⇒ false ≡ true
e-right = refl
