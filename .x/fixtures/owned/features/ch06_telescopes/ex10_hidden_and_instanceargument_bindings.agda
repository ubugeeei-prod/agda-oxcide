-- feature: telescopes/hiding and modalities
-- expect: accept
-- note: adapted from the Agda user manual (telescopes.lagda.rst), MIT license
-- note: Copyright (c) 2005-2025 remains with the authors.
module ch06_telescopes.ex10_hidden_and_instanceargument_bindings where

-- Bindings in a telescope may be implicit or instance arguments.

postulate
  List   : Set → Set
  Monoid : Set → Set
  mconcat : {A : Set} {{monoidA : Monoid A}} → List A → A
