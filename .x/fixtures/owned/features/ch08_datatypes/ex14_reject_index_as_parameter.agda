-- feature: datatypes/indexed datatypes
-- expect: reject
-- agda-error: zero != n of type Nat
module ch08_datatypes.ex14_reject_index_as_parameter where

-- A value declared before the colon is a parameter; constructors cannot
-- target a different value for it.

open import Agda.Builtin.Nat

data Vec (A : Set) (n : Nat) : Set where
  []  : Vec A zero
