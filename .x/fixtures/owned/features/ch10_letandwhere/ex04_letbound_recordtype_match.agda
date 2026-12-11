-- feature: letandwhere/let-expressions
-- expect: accept
-- note: adapted from the Agda user manual (let-and-where.lagda.rst), MIT license
-- note: Copyright (c) 2005-2025 remains with the authors.
module ch10_letandwhere.ex04_letbound_recordtype_match where

-- Matching on a record type is allowed in the left-hand side of a
-- let-bound function.

open import Agda.Builtin.Nat

record _×_ (A B : Set) : Set where
  constructor _,_
  field
    fst : A
    snd : B

g : Nat
g = let h : Nat × Nat → Nat
        h (x , y) = x + y
     in h (1 , 2)
