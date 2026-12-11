{-# OPTIONS --safe #-}
-- feature: postulates/consistency
-- expect: accept
-- note: adapted from the Agda user manual (postulates.lagda.rst), MIT license
-- note: Copyright (c) 2005-2025 remains with the authors.
module ch12_postulates.ex08_parameterised_assumptions where

-- The preferable way to work with assumptions is a module parameterised by
-- them; this is accepted even under --safe.

data False : Set where

explode : False → (A : Set) → A
explode ()

module Absurd (bt : False) where
  anything : (A : Set) → A
  anything = explode bt

module M (A B : Set) (a : A) (b : B)
         (_=AB=_ : A → B → Set) (a==b : a =AB= b) where
  related : a =AB= b
  related = a==b
