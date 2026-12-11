-- feature: function_types/notational conventions
-- expect: accept
-- note: adapted from the Agda user manual (function-types.lagda.rst), MIT license
-- note: Copyright (c) 2005-2025 remains with the authors.
module ch03_function_types.ex09_universal_quantifier_notation (A C : Set) where

-- `forall` (or `∀`) introduces a binder whose type may be omitted, in which
-- case the type is `_` and must be inferred.

open import Agda.Builtin.Equality

typed : (forall (x : A) → C) ≡ ((x : A) → C)
typed = refl

untyped : (forall x → C) ≡ ((x : A) → C)
untyped = refl

several : (∀ x y → C) ≡ (∀ x → ∀ y → C)
several = refl {x = (x y : A) → C}
