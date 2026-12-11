-- feature: letandwhere/let-expressions
-- expect: reject
-- agda-error: [UnequalTerms]
module ch10_letandwhere.ex26_reject_letbound_as_argument where

-- The arguments of a let-bound function become lambda binders. An
-- as-pattern names the binder and the record pattern inside it binds its
-- fields as projections of a value of its own, and the two disagree.

open import Agda.Builtin.Nat

record P : Set where
  constructor _,_
  field
    a b : Nat

first : Nat
first = let f : P → Nat
            f p@(x , y) = x
        in  f (1 , 2)
