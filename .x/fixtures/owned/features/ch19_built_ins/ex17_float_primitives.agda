-- feature: built_ins/floats
-- expect: accept
module ch19_built_ins.ex17_float_primitives where

-- `Agda.Builtin.Float` binds `FLOAT` and declares IEEE 754 primitives:
-- arithmetic, comparisons, predicates, and exact conversions.

open import Agda.Builtin.Bool
open import Agda.Builtin.Int
open import Agda.Builtin.Maybe
open import Agda.Builtin.Sigma
open import Agda.Builtin.Equality
open import Agda.Builtin.Float

sum : primFloatEquality (primFloatPlus 0.5 0.25) 0.75 ≡ true
sum = refl

ordered : primFloatLess 1.0 2.0 ≡ true
ordered = refl

notANumber : primFloatIsNaN (primFloatDiv 0.0 0.0) ≡ true
notANumber = refl

nanIsUnequal : primFloatEquality (primFloatDiv 0.0 0.0) (primFloatDiv 0.0 0.0) ≡ false
nanIsUnequal = refl

safe : primFloatIsSafeInteger 9007199254740991.0 ≡ true
safe = refl

unsafe : primFloatIsSafeInteger 9007199254740992.0 ≡ false
unsafe = refl

rounded : primFloatRound 2.5 ≡ just (pos 2)
rounded = refl

floored : primFloatFloor -0.5 ≡ just (negsuc 0)
floored = refl

infinite : primFloatRound (primFloatDiv 1.0 0.0) ≡ nothing
infinite = refl

decoded : primFloatDecode 6.0 ≡ just (pos 3 , pos 1)
decoded = refl
