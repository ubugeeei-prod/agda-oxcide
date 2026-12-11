-- feature: mixfix_operators/precedence
-- expect: accept
-- note: adapted from the Agda user manual (mixfix-operators), MIT license
module ch14_mixfix_operators.ex08_lower_precedence where

-- `_and’_` at level 15 binds looser than `_⇒_` at the default level 20.

open import Agda.Builtin.Bool
open import Agda.Builtin.Equality

_⇒_ : Bool → Bool → Bool
true  ⇒ b = b
false ⇒ _ = true

_and’_ : Bool → Bool → Bool
true  and’ x = x
false and’ _ = false

infix 15 _and’_

p-⇒ : {x y z : Bool} → x and’ y ⇒ z ≡ x and’ (y ⇒ z)
p-⇒ = refl

e-⇒ : false and’ true ⇒ false ≡ false
e-⇒ = refl
