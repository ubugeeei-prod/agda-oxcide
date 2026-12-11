-- feature: lexical_structure/names
-- expect: reject
-- agda-error: Not in scope
module ch01_lexical_structure.ex08_reject_operator_without_whitespace where

-- Without whitespace, `1+2` is read as a single unbound name rather than an
-- application of `_+_`.

open import Agda.Builtin.Nat

sum : Nat
sum = 1+2
