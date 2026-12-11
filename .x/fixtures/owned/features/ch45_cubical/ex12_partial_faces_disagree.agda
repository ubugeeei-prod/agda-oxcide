{-# OPTIONS --cubical #-}
-- feature: cubical/partial-elements
-- expect: reject
-- agda-error: true != false of type Bool
module ch45_cubical.ex12_partial_faces_disagree where

-- Where two faces of a partial element overlap, their values must agree.

open import Agda.Builtin.Bool
open import ch45_cubical.ex01_path_basics

clash : (i j : I) → Partial (i ∨ (i ∧ j)) Bool
clash i j = λ where
  (i = i1)          → true
  (i = i1) (j = i1) → false
