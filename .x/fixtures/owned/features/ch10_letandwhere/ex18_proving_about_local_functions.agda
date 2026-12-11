-- feature: letandwhere/proving properties
-- expect: accept
module ch10_letandwhere.ex18_proving_about_local_functions where

-- A named where-module lets a proof refer to the local function of the
-- parent definition.

open import Agda.Builtin.Equality
open import Agda.Builtin.List

reverse : {A : Set} → List A → List A
reverse {A} xs = rev-append xs []
  module Rev where
  rev-append : List A → List A → List A
  rev-append []       ys = ys
  rev-append (x ∷ xs) ys = rev-append xs (x ∷ ys)

unfold : {A : Set} (xs : List A) → reverse xs ≡ Rev.rev-append xs xs []
unfold xs = refl
