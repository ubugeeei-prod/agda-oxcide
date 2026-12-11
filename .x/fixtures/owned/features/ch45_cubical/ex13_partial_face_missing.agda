{-# OPTIONS --cubical #-}
-- feature: cubical/partial-elements
-- expect: reject
-- agda-error: i ∨ ~ i != ~ i of type I
module ch45_cubical.ex13_partial_face_missing where

-- The face clauses must cover the whole formula `φ`.

open import Agda.Builtin.Bool
open import ch45_cubical.ex01_path_basics

halfDefined : (i : I) → Partial (i ∨ ~ i) Bool
halfDefined i (i = i0) = true
