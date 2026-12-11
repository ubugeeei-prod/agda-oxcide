-- feature: mixfix_operators/ambiguity_and_scope
-- expect: accept
module ch14_mixfix_operators.ex18_fixity_scope where

-- A fixity declaration applies throughout its scope, including uses before
-- it, and travels with the name when the module is opened.

open import Agda.Builtin.Nat
open import Agda.Builtin.Equality

module Arith where
  _⊖_ : Nat → Nat → Nat
  m ⊖ n = m - n

  early : Nat
  early = 10 ⊖ 3 ⊖ 2

  infixl 6 _⊖_

open Arith

later : 10 ⊖ 3 ⊖ 2 ≡ early
later = refl

grouped : early ≡ 5
grouped = refl
