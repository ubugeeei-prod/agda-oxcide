{-# OPTIONS --sized-types #-}
-- feature: sized-types/size-univ
-- expect: reject
-- agda-error: Could not parse the left-hand side predecessor (↑ i)
module ch43_sized_types.ex09_match_on_size where

-- Sizes are not data. `↑_` is not a constructor, so a definition cannot
-- match on a size to take it apart.

open import Agda.Builtin.Size

predecessor : Size → Size
predecessor (↑ i) = i
