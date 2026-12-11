-- feature: function_types/notational conventions
-- expect: accept
-- note: adapted from the Agda user manual (function-types.lagda.rst), MIT license
-- note: Copyright (c) 2005-2025 remains with the authors.
module ch03_function_types.ex08_binder_notation (A B C : Set) where

-- Grouped and shared binders are only notation: each pair of types below
-- is definitionally equal.

open import Agda.Builtin.Equality

grouped : ((x : A) (y : B) → C) ≡ ((x : A) → (y : B) → C)
grouped = refl

shared : ((x y : A) → C) ≡ ((x : A) (y : A) → C)
shared = refl
