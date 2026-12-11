{-# OPTIONS --cubical #-}
-- feature: cubical/interval-and-paths
-- expect: reject
-- agda-error: (i : I) → A !=< x ≡ x
module ch45_cubical.ex05_typed_lambda_not_path where

-- Typed lambdas are reserved for functions, so they cannot form a path.

open import ch45_cubical.ex01_path_basics

stay : {A : Set} {x : A} → x ≡ x
stay {x = x} = λ (i : I) → x
