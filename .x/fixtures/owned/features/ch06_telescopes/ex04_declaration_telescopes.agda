-- feature: telescopes/where telescopes appear
-- expect: accept
-- note: adapted from the Agda user manual (telescopes.lagda.rst), MIT license
-- note: Copyright (c) 2005-2025 remains with the authors.
module ch06_telescopes.ex04_declaration_telescopes where

-- Telescopes appear in function types and in the parameters of data
-- types, record types, and modules.

open import Agda.Builtin.Nat

postulate
  Vec : Set → Nat → Set
  f : (A : Set) (n : Nat) (v : Vec A n) → Nat

data D (A : Set) (n : Nat) (v : Vec A n) : Set where
  d : D A n v

record R (A : Set) (n : Nat) (v : Vec A n) : Set where
  field r : A

module M (A : Set) (n : Nat) (v : Vec A n) where
  size : Nat
  size = f A n v
