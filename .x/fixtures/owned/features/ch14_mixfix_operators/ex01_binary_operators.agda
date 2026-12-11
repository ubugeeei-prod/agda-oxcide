-- feature: mixfix_operators/name_parts
-- expect: accept
-- note: adapted from the Agda user manual (mixfix-operators), MIT license
module ch14_mixfix_operators.ex01_binary_operators where

-- Underscores mark argument positions. Operators are defined by clauses
-- written in operator form and applied either way.

open import Agda.Builtin.Bool
open import Agda.Builtin.Equality

_⇒_ : Bool → Bool → Bool
true  ⇒ b = b
false ⇒ _ = true

_and_ : Bool → Bool → Bool
true  and x = x
false and _ = false

operatorForm : true and false ≡ false
operatorForm = refl

prefixForm : _⇒_ false true ≡ true
prefixForm = refl
