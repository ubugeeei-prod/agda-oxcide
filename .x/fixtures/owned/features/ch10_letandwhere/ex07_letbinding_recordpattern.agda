-- feature: letandwhere/let binding record patterns
-- expect: accept
module ch10_letandwhere.ex07_letbinding_recordpattern where

-- `let (c x y z) = t in u` binds each variable to the matching projection
-- of `t`.

open import Agda.Builtin.Equality
open import Agda.Builtin.Nat

record Triple : Set where
  constructor c
  field
    f g h : Nat

sum : Triple → Nat
sum t = let (c x y z) = t in x + y + z

by-projections : (t : Triple) → sum t ≡ Triple.f t + Triple.g t + Triple.h t
by-projections t = refl
