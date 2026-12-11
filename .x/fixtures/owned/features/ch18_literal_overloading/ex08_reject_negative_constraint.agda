-- feature: literal_overloading/negative_numbers
-- expect: reject
-- agda-error: No instance of type NegativeInt .Negative.Constraint 3 was found
module ch18_literal_overloading.ex08_reject_negative_constraint where

-- A `Negative Int` instance whose constraint admits only `-1` and `-2`:
-- the literal `-3` leaves an unsolvable instance of the empty type.

open import Agda.Builtin.Nat
open import Agda.Builtin.Int
open import Agda.Builtin.Unit
open import Agda.Builtin.FromNeg

data ⊥ : Set where

Small : Nat → Set
Small 1 = ⊤
Small 2 = ⊤
Small _ = ⊥

instance
  NegativeInt : Negative Int
  NegativeInt .Negative.Constraint n = Small n
  NegativeInt .Negative.fromNeg zero    = pos 0
  NegativeInt .Negative.fromNeg (suc n) = negsuc n

fine : Int
fine = -2

broken : Int
broken = -3
