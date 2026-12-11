-- feature: mutualrecursion/interleaved mutual blocks
-- expect: accept
-- note: adapted from the Agda user manual (mutual-recursion.lagda.rst), MIT license
-- note: Copyright (c) 2005-2025 remains with the authors.
module ch11_mutualrecursion.ex02_interleavedmutual_datatypes where

-- Data and record declarations can be split into a signature and one or
-- more `data … where` blocks; `data _ where` adds constructors to
-- whichever datatypes their types name.

open import Agda.Builtin.Nat

interleaved mutual
  record _×_ (A B : Set) : Set
  data U : Set
  El : U → Set

  data U where `Nat : U
  El `Nat = Nat

  record _×_ A B where
    inductive; constructor _,_
    field fst : A; snd : B

  data _ where
    _`×_ : (A B : U) → U
  El (A `× B) = El A × El B

ty-example : U
ty-example = `Nat `× ((`Nat `× `Nat) `× `Nat)

val-example : El ty-example
val-example = 0 , ((1 , 2) , 3)
