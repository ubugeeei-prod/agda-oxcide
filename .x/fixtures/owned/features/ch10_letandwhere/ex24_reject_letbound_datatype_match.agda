-- feature: letandwhere/let-expressions
-- expect: reject
-- agda-error: [ShouldBeRecordPattern]
module ch10_letandwhere.ex24_reject_letbound_datatype_match where

-- The arguments of a let-bound function become lambda binders, so a
-- constructor pattern there must be a record pattern. A datatype with a
-- single constructor is still no record.

open import Agda.Builtin.Nat

data Box : Set where
  box : Nat → Box

unbox : Box → Nat
unbox b = let f : Box → Nat
              f (box n) = n
          in  f b
