-- feature: syntactic_sugar/idiom_brackets
-- expect: reject
-- agda-error: _<*>_ needs to be in scope to use idiom brackets
module ch16_syntactic_sugar.ex21_reject_idiom_single_without_ap where

-- Even a single bare term needs an applicative application operator in
-- scope. A pure function alone does not enable the bracket notation.

open import Agda.Builtin.Nat

pure : Nat → Nat
pure n = n

number : Nat
number = (| 4 |)
