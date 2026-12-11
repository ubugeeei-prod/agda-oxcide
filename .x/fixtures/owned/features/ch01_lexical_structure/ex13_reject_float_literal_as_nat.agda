-- feature: lexical_structure/literals/floats
-- expect: reject
-- agda-error: Float != Nat
module ch01_lexical_structure.ex13_reject_float_literal_as_nat where

-- Float literals always denote built-in floats and cannot be overloaded, so
-- `1.5` is not a natural number.

open import Agda.Builtin.Nat
open import Agda.Builtin.Float

half : Nat
half = 1.5
