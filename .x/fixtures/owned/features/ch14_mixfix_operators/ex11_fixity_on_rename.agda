-- feature: mixfix_operators/precedence
-- expect: accept
-- note: adapted from the Agda user manual (mixfix-operators), MIT license
module ch14_mixfix_operators.ex11_fixity_on_rename where

-- A renaming directive gives the new name its own fixity; the original name
-- keeps the original fixity.

open import Agda.Builtin.Nat using (Nat; _-_)
open import Agda.Builtin.Equality

module M where
  _∙_ : Nat → Nat → Nat
  m ∙ n = m - n

open M using (_∙_)
open M renaming (_∙_ to infixl 10 _*_)

leftAssociated : 10 * 3 * 2 ≡ (10 ∙ 3) ∙ 2
leftAssociated = refl
