-- feature: letandwhere/scope of the local declarations
-- expect: accept
-- note: adapted from the Agda user manual (let-and-where.lagda.rst), MIT license
-- note: Copyright (c) 2005-2025 remains with the authors.
module ch10_letandwhere.ex16_hidden_parent_anonymous_whereblock where

-- A private parent does not make the definitions of its `module _ where`
-- block private.

module Parent₂ where
  private
    parent = local
      module _ where
      local = Set

test₂ = Parent₂.local
