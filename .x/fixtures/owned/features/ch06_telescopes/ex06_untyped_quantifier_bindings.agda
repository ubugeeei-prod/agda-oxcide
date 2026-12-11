-- feature: telescopes/omitted binding types
-- expect: accept
-- note: adapted from the Agda user manual (telescopes.lagda.rst), MIT license
-- note: Copyright (c) 2005-2025 remains with the authors.
module ch06_telescopes.ex06_untyped_quantifier_bindings where

-- In a function type, binding types may be omitted when the telescope
-- starts with `∀` (or `forall`).

open import Agda.Builtin.Nat

postulate
  Vec : Set → Nat → Set
  f  : ∀ A n (v : Vec A n) → Nat
  f′ : forall A n (v : Vec A n) → Nat
