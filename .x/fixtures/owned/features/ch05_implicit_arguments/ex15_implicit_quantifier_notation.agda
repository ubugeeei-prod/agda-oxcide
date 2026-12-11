-- feature: implicit_arguments/implicit ∀
-- expect: accept
-- note: adapted from the Agda user manual (implicit-arguments.lagda.rst), MIT license
-- note: Copyright (c) 2005-2025 remains with the authors.
module ch05_implicit_arguments.ex15_implicit_quantifier_notation (A B : Set) where

-- `∀` has implicit variants; their binder types may be omitted.

open import Agda.Builtin.Equality

typed : (∀ {x : A} → B) ≡ ({x : A} → B)
typed = refl

untyped : (∀ {x} → B) ≡ ({x : A} → B)
untyped = refl

several : (∀ {x y} → B) ≡ (∀ {x} → ∀ {y} → B)
several = refl {x = {x y : A} → B}
