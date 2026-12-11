-- feature: mixfix_operators/precedence
-- expect: accept
-- note: adapted from the Agda user manual (mixfix-operators), MIT license
module ch14_mixfix_operators.ex07_higher_precedence where

-- `_and_` at level 30 binds tighter than `_⇒_` at the default level 20.

open import Agda.Builtin.Bool
open import Agda.Builtin.Equality

_⇒_ : Bool → Bool → Bool
true  ⇒ b = b
false ⇒ _ = true

_and_ : Bool → Bool → Bool
true  and x = x
false and _ = false

infix 30 _and_

p-and : {x y z : Bool} → x and y ⇒ z ≡ (x and y) ⇒ z
p-and = refl

e-and : false and true ⇒ false ≡ true
e-and = refl
