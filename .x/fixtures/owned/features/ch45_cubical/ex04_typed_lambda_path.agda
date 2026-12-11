{-# OPTIONS --cubical #-}
-- feature: cubical/interval-and-paths
-- expect: accept
-- note: adapted from the Agda user manual (cubical), MIT license
module ch45_cubical.ex04_typed_lambda_path where

-- A lambda with a typed interval binder forms a function out of `I`,
-- which is a different type from a path.

open import ch45_cubical.ex01_path_basics

constantly : {A : Set} {x : A} → I → A
constantly {x = x} = λ (i : I) → x
