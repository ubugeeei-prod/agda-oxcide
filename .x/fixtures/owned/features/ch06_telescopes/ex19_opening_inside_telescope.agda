-- feature: telescopes/let bindings in telescopes
-- expect: accept
-- note: adapted from the Agda user manual (telescopes.lagda.rst), MIT license
-- note: Copyright (c) 2005-2025 remains with the authors.
module ch06_telescopes.ex19_opening_inside_telescope where

-- A module can be opened in a telescope, with `let open` or just `open`.

module M (X : Set) where
  Twice : Set
  Twice = X

module M1 (X : Set) (let open M X) where
  same : Set
  same = Twice

module M2 (X : Set) (open M X) where
  same : Set
  same = Twice
