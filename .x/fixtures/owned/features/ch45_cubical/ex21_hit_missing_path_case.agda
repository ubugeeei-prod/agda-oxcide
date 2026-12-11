{-# OPTIONS --cubical #-}
-- feature: cubical/higher-inductive-types
-- expect: reject
-- agda-error: Incomplete pattern matching for onlyBase. Missing cases:
module ch45_cubical.ex21_hit_missing_path_case where

-- Path constructors are constructors: a function out of the circle must
-- also give a clause for `loop`.

open import Agda.Builtin.Bool
open import ch45_cubical.ex18_circle_and_torus

onlyBase : S¹ → Bool
onlyBase base = true
