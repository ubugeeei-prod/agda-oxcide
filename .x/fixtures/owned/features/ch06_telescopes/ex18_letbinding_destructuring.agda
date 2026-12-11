-- feature: telescopes/let bindings in telescopes
-- expect: accept
-- note: adapted from the Agda user manual (telescopes.lagda.rst), MIT license
-- note: Copyright (c) 2005-2025 remains with the authors.
module ch06_telescopes.ex18_letbinding_destructuring where

-- Any valid let binding may appear in a telescope, including one that
-- matches on a record.

open import Agda.Builtin.Bool
open import Agda.Builtin.Nat

record _×_ (A B : Set) : Set where
  constructor _,_
  field
    fst : A
    snd : B

postulate
  IsTrue : Bool → Set
  h : (f : Nat → Bool × Bool) (let (x0 , y0) = f 0) (tx : IsTrue x0) → IsTrue y0
