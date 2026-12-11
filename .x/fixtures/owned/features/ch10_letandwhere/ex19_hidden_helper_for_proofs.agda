-- feature: letandwhere/proving properties
-- expect: accept
-- note: adapted from the Agda user manual (let-and-where.lagda.rst), MIT license
-- note: Copyright (c) 2005-2025 remains with the authors.
module ch10_letandwhere.ex19_hidden_helper_for_proofs where

-- Alternatively, a private top-level helper stays invisible to importers
-- but can still be used in proofs in this module.

open import Agda.Builtin.Equality
open import Agda.Builtin.List

private
  rev-append : {A : Set} → List A → List A → List A
  rev-append []       ys = ys
  rev-append (x ∷ xs) ys = rev-append xs (x ∷ ys)

reverse′ : {A : Set} → List A → List A
reverse′ xs = rev-append xs []

unfold : {A : Set} (xs : List A) → reverse′ xs ≡ rev-append xs []
unfold xs = refl
