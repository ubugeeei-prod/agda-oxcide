{-# OPTIONS --erasure #-}
-- feature: lambda_abstraction/pattern lambda
-- expect: accept
-- note: adapted from the Agda user manual (lambda-abstraction.lagda.rst), MIT license
-- note: Copyright (c) 2005-2025 remains with the authors.
module ch04_lambda_abstraction.ex20_erased_matching_lambda where

-- Writing `@0` or `@erased` before a pattern lambda makes the whole
-- generated definition erased.

@0 _ : @0 Set → Set
_ = λ @0 { A → A }

@0 _ : @0 Set → Set
_ = λ @erased where
  A → A
