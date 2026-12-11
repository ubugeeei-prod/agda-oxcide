-- feature: telescopes/let bindings in telescopes
-- expect: accept
-- note: adapted from the Agda user manual (telescopes.lagda.rst), MIT license
-- note: Copyright (c) 2005-2025 remains with the authors.
module ch06_telescopes.ex16_letbinding_scope_over_body where

-- A `let` in a module telescope is in scope in the whole module.

postulate
  List : Set → Set
  _++_ : {A : Set} → List A → List A → List A

module O (X : Set) (let LX = List X) (l : LX) where
  extend : LX → LX
  extend m = l ++ m
