-- feature: letandwhere/where-blocks
-- expect: accept
-- note: adapted from the Agda user manual (let-and-where.lagda.rst), MIT license
-- note: Copyright (c) 2005-2025 remains with the authors.
module ch10_letandwhere.ex10_whereblock_definitions where

-- A where-block attaches arbitrary local definitions to a clause,
-- including recursive functions defined by pattern matching.

open import Agda.Builtin.List

reverse : {A : Set} → List A → List A
reverse {A} xs = rev-append xs []
  where
  rev-append : List A → List A → List A
  rev-append []       ys = ys
  rev-append (x ∷ xs) ys = rev-append xs (x ∷ ys)
