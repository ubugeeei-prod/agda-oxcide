-- feature: mixfix_operators/operators_in_telescopes
-- expect: accept
module ch14_mixfix_operators.ex20_telescope_fixity_workaround where

-- The workaround from the manual: a `let` in the telescope rebinds the
-- operator together with a fixity declaration.

open import Agda.Builtin.Nat
open import Agda.Builtin.Equality

module Sums {A : Set} (_+_ : A → A → A) (let infixl 5 _+_; _+_ = _+_) where
  sum3 : A → A → A → A
  sum3 a b c = a + b + c

minus : Sums.sum3 _-_ 10 3 2 ≡ 5
minus = refl
