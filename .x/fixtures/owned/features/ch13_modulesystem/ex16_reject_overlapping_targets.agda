-- feature: module_system/name_modifiers
-- expect: reject
-- agda-error: Ambiguous imports from module A for xs
module ch13_modulesystem.ex16_reject_overlapping_targets where

-- The names introduced by `using` and `renaming` may not overlap: here both
-- would bind `xs`.

module A where
  postulate xs ys : Set

open A using (xs) renaming (ys to xs)
