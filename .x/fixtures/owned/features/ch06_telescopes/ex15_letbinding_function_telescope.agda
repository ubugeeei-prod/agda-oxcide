-- feature: telescopes/let bindings in telescopes
-- expect: accept
-- note: adapted from the Agda user manual (telescopes.lagda.rst), MIT license
-- note: Copyright (c) 2005-2025 remains with the authors.
module ch06_telescopes.ex15_letbinding_function_telescope where

-- A parenthesised `let` without `in` may appear in the telescope of a
-- function type.

open import Agda.Builtin.Nat

postulate
  Vec : Set → Nat → Set
  g : (x : Nat) (let y = x + x) (v : Vec Nat y) → Nat
