-- feature: telescopes/record patterns
-- expect: reject
-- agda-error: Expected record pattern
module ch06_telescopes.ex09_reject_destructuring_datatype where

-- Only record types can be taken apart in a binding; a pair defined as a
-- data type cannot.

open import Agda.Builtin.Bool
open import Agda.Builtin.Nat

data Pair (A B : Set) : Set where
  _,_ : A → B → Pair A B

module N ((x , y) : Pair Nat Bool) where
  number : Nat
  number = x
