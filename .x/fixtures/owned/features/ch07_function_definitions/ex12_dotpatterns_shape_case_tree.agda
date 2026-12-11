{-# OPTIONS --exact-split #-}
-- feature: function_definitions/dot patterns
-- expect: accept
-- note: adapted from the Agda user manual (function-definitions.lagda.rst), MIT license
-- note: Copyright (c) 2005-2025 remains with the authors.
module ch07_function_definitions.ex12_dotpatterns_shape_case_tree where

-- Dotting the first argument makes Agda split on the second argument
-- first, so every clause holds definitionally and --exact-split accepts
-- the definition.

open import Agda.Builtin.Nat

data Fin : Nat → Set where
  fzero : {n : Nat} → Fin (suc n)
  fsuc  : {n : Nat} → Fin n → Fin (suc n)

foo : (n : Nat) (k : Fin n) → Nat
foo .(suc zero)    (fzero {zero})  = zero
foo .(suc (suc n)) (fzero {suc n}) = zero
foo .(suc _)       (fsuc k)        = zero
