-- feature: letandwhere/scope of the local declarations
-- expect: accept
-- note: adapted from the Agda user manual (let-and-where.lagda.rst), MIT license
-- note: Copyright (c) 2005-2025 remains with the authors.
module ch10_letandwhere.ex15_hidden_parent_named_whereblock where

-- If the parent is private, its named where-module is private too, but
-- the declarations inside it are not, so a public alias exposes them.

module Parent₁ where
  private
    parent = local
      module Private where
      local = Set
  module Public = Private

test₁ = Parent₁.Public.local
