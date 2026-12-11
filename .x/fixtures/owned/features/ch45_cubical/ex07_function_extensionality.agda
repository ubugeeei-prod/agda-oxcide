{-# OPTIONS --cubical #-}
-- feature: cubical/interval-and-paths
-- expect: accept
-- note: adapted from the Agda user manual (cubical), MIT license
module ch45_cubical.ex07_function_extensionality where

-- Function extensionality is a one-line proof: swap the arguments.

open import ch45_cubical.ex01_path_basics

funExt : {A : Set} {B : A → Set} {f g : (x : A) → B x} →
         ((x : A) → f x ≡ g x) → f ≡ g
funExt p i x = p x i
