-- feature: module_system/name_modifiers
-- expect: accept
-- note: adapted from the Agda user manual (module-system), MIT license
module ch13_modulesystem.ex21_fixity_change_on_rename where

-- A renaming can assign a new fixity: `_&_` (infixr 10) becomes `_+_`
-- (infixl 8), and `_^_` gains infixl 10.

open import Agda.Builtin.Equality

module ArithFoo where
  postulate
    A : Set
    _&_ _^_ : A → A → A
  infixr 10 _&_

open ArithFoo renaming (_&_ to infixl 8 _+_; _^_ to infixl 10 _^_)

leftNested : (a b c : A) → a + b + c ≡ (a + b) + c
leftNested a b c = refl

tighter : (a b c : A) → a + b ^ c ≡ a + (b ^ c)
tighter a b c = refl
