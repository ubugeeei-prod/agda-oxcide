-- feature: implicit_arguments/giving implicit arguments
-- expect: accept
-- note: adapted from the Agda user manual (implicit-arguments.lagda.rst), MIT license
-- note: Copyright (c) 2005-2025 remains with the authors.
module ch05_implicit_arguments.ex04_explicit_implicit_argument
  (A : Set) (C : A → Set) where

-- Curly braces give an implicit argument explicitly. Both applications of
-- `subst` are the same term.

open import Agda.Builtin.Equality

subst : {X : Set} (P : X → Set) {x y : X} → x ≡ y → P x → P y
subst P refl px = px

module _ (x y : A) (eq : x ≡ y) (cx : C x) where
  short : C y
  short = subst C eq cx

  long : C y
  long = subst {_} C {_} {_} eq cx

  same : short ≡ long
  same = refl
