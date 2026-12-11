-- feature: datatypes/strict positivity
-- expect: accept
module ch08_datatypes.ex15_strictly_positive_nesting where

-- The datatype may occur as the result of a function argument or as the
-- parameter of another strictly positive datatype.

open import Agda.Builtin.List
open import Agda.Builtin.Nat

data Rose : Set where
  rose : List Rose → Rose

data Branching : Set where
  node : (Nat → Branching) → Branching
