{-# OPTIONS --cubical #-}
-- feature: cubical/partial-elements
-- expect: accept
-- note: adapted from the Agda user manual (cubical), MIT license
module ch45_cubical.ex11_partial_elements where

-- `Partial φ A` holds elements defined only where `φ = i1`. Face clauses
-- like `(i = i0)` introduce them, overlapping faces must agree, and
-- `Partial i0 A` is empty.

open import Agda.Builtin.Bool
open import ch45_cubical.ex01_path_basics

ends : (i : I) → Partial (i ∨ ~ i) Bool
ends i (i = i0) = true
ends i (i = i1) = false

ends′ : (i : I) → Partial (i ∨ ~ i) Bool
ends′ i = λ where
  (i = i0) → true
  (i = i1) → false

overlapping : (i j : I) → Partial (~ i ∨ i ∨ (i ∧ j)) Bool
overlapping i j = λ where
  (i = i1)          → true
  (i = i1) (j = i1) → true
  (i = i0)          → false

nowhere : {A : Set} → Partial i0 A
nowhere = λ ()
