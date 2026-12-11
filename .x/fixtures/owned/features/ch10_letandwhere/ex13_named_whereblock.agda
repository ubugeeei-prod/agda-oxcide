-- feature: letandwhere/scope of the local declarations
-- expect: accept
-- note: adapted from the Agda user manual (let-and-where.lagda.rst), MIT license
-- note: Copyright (c) 2005-2025 remains with the authors.
module ch10_letandwhere.ex13_named_whereblock where

-- A where-block named with `module Rev where` is visible outside the
-- parent clause as a module parameterised by the clause's variables.

open import Agda.Builtin.List

reverse : {A : Set} → List A → List A
reverse {A} xs = rev-append xs []
  module Rev where
  rev-append : List A → List A → List A
  rev-append []       ys = ys
  rev-append (x ∷ xs) ys = rev-append xs (x ∷ ys)

outside : {A : Set} (xs : List A) → List A → List A → List A
outside = Rev.rev-append
