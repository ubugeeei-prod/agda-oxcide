-- feature: mixfix_operators/associativity
-- expect: accept
-- note: adapted from the Agda user manual (mixfix-operators), MIT license
module ch14_mixfix_operators.ex13_left_associative where

-- `infixl` groups a chain of the same operator to the left. The fixity
-- declaration may come before the definition.

open import Agda.Builtin.Bool
open import Agda.Builtin.Equality

infixl 20 _⇒’_

_⇒’_ : Bool → Bool → Bool
true  ⇒’ b = b
false ⇒’ _ = true

p-left : {x y z : Bool} → x ⇒’ y ⇒’ z ≡ (x ⇒’ y) ⇒’ z
p-left = refl

e-left : false ⇒’ true ⇒’ false ≡ false
e-left = refl
