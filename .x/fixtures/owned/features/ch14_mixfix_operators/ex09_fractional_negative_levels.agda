-- feature: mixfix_operators/precedence
-- expect: accept
module ch14_mixfix_operators.ex09_fractional_negative_levels where

-- Precedence levels are numbers that may be negative or fractional. At
-- level -1.5, `_⊕_` even binds looser than `_≡_` (level 4).

open import Agda.Builtin.Nat
open import Agda.Builtin.Equality

_⊕_ : Nat → Nat → Nat
_⊗_ : Nat → Nat → Nat
m ⊕ n = m + n
m ⊗ n = m * n

infixl -1.5 _⊕_
infixl 2.25 _⊗_

mixed : (1 ⊕ 2 ⊗ 3) ≡ 7
mixed = refl
