{-# OPTIONS --cubical #-}
-- feature: cubical/higher-inductive-types
-- expect: reject
-- agda-error: line1 j != line2 j of type Torus
module ch45_cubical.ex19_hit_boundary_mismatch where

-- A clause for a path constructor must respect its boundary. Swapping
-- the two lines leaves the square case with the wrong sides.

open import Agda.Builtin.Sigma
open import ch45_cubical.ex01_path_basics
open import ch45_cubical.ex18_circle_and_torus

c2tSwapped : Σ S¹ (λ _ → S¹) → Torus
c2tSwapped (base   , base)   = point
c2tSwapped (loop i , base)   = line2 i
c2tSwapped (base   , loop j) = line1 j
c2tSwapped (loop i , loop j) = square i j
