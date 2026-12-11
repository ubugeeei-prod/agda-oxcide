-- feature: letandwhere/more examples
-- expect: accept
-- note: adapted from the Agda user manual (let-and-where.lagda.rst), MIT license
-- note: Copyright (c) 2005-2025 remains with the authors.
module ch10_letandwhere.ex21_unsigned_local_definitions where

-- Local definitions without signatures, in a let and in a where.

open import Agda.Builtin.List
open import Agda.Builtin.Nat

_++_ : {A : Set} → List A → List A → List A
[]       ++ ys = ys
(x ∷ xs) ++ ys = x ∷ (xs ++ ys)

[_] : {A : Set} → A → List A
[ x ] = x ∷ []

h : Nat → List Nat
h zero    = [ zero ]
h (suc n) = let sing = [ suc n ]
            in  sing ++ h n

h′ : Nat → List Nat
h′ zero    = [ zero ]
h′ (suc n) = sing ++ h′ n
  where sing = [ suc n ]
