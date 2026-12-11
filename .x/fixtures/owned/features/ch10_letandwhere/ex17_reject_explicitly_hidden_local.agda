-- feature: letandwhere/scope of the local declarations
-- expect: reject
-- agda-error: Not in scope:
-- note: adapted from the Agda user manual (let-and-where.lagda.rst), MIT license
-- note: Copyright (c) 2005-2025 remains with the authors.
module ch10_letandwhere.ex17_reject_explicitly_hidden_local where

-- Local definitions can be declared private explicitly, after which they
-- are not in scope outside the module.

module Parent₃ where
  parent = local
    module _ where
    private
      local = Set

test₃ = Parent₃.local
