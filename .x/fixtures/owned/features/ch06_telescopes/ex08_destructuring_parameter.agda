-- feature: telescopes/record patterns
-- expect: accept
-- note: adapted from the Agda user manual (telescopes.lagda.rst), MIT license
-- note: Copyright (c) 2005-2025 remains with the authors.
module ch06_telescopes.ex08_destructuring_parameter where

-- A binding of record type can be taken apart by a pattern.

open import Agda.Builtin.Bool
open import Agda.Builtin.Nat

record _×_ (A B : Set) : Set where
  constructor _,_
  field
    fst : A
    snd : B

module N ((x , y) : Nat × Bool) where
  number : Nat
  number = x

  flag : Bool
  flag = y
