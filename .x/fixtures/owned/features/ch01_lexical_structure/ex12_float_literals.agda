-- feature: lexical_structure/literals/floats
-- expect: accept
module ch01_lexical_structure.ex12_float_literals where

-- Float literals use a decimal point, an exponent, or both, with an
-- optional leading minus sign. They denote built-in floats.

open import Agda.Builtin.Float
open import Agda.Builtin.Bool
open import Agda.Builtin.Equality

one : Float
one = 1.0

large : Float
large = -5.0e+12

tiny : Float
tiny = 1.01e-16

exponentOnly : primFloatEquality 50e3 50000.0 ≡ true
exponentOnly = refl

upperExponent : primFloatEquality 4.2E9 4200000000.0 ≡ true
upperExponent = refl
