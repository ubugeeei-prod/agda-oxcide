-- feature: literal_overloading/negative_numbers
-- expect: accept
module ch18_literal_overloading.ex07_negative_literals where

-- `FROMNEG` (here from `Agda.Builtin.FromNeg`) desugars `-n` to
-- `fromNeg n`, where `n` is a built-in natural.

open import Agda.Builtin.Nat
open import Agda.Builtin.Int
open import Agda.Builtin.Unit
open import Agda.Builtin.Equality
open import Agda.Builtin.FromNeg

instance
  NegativeInt : Negative Int
  NegativeInt .Negative.Constraint _       = ⊤
  NegativeInt .Negative.fromNeg zero       = pos 0
  NegativeInt .Negative.fromNeg (suc n)    = negsuc n

minusThree : Int
minusThree = -3

encoded : minusThree ≡ negsuc 2
encoded = refl

minusOne : Int
minusOne = -1

minusOneEncoded : minusOne ≡ negsuc 0
minusOneEncoded = refl
