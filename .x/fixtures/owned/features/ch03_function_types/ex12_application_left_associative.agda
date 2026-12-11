-- feature: function_types/notational conventions
-- expect: accept
-- note: adapted from the Agda user manual (function-types.lagda.rst), MIT license
-- note: Copyright (c) 2005-2025 remains with the authors.
module ch03_function_types.ex12_application_left_associative
  (A B C : Set) (f : A → B → C) (a : A) (b : B) where

-- Application associates to the left: `f a b` means `(f a) b`.

open import Agda.Builtin.Equality

left : f a b ≡ (f a) b
left = refl
