-- feature: implicit_arguments/insertion
-- expect: accept
-- note: adapted from the Agda user manual (implicit-arguments.lagda.rst), MIT license
-- note: Copyright (c) 2005-2025 remains with the authors.
module ch05_implicit_arguments.ex06_trailing_insertion
  (A : Set) (C : A → Set) (a b : A) where

-- Implicit arguments are also inserted at the end of an application when
-- the expected type requires it.

open import Agda.Builtin.Equality

subst : {X : Set} (P : X → Set) {x y : X} → x ≡ y → P x → P y
subst P refl px = px

inserted : a ≡ b → C a → C b
inserted = subst C

written : a ≡ b → C a → C b
written = subst C {_} {_}

same : inserted ≡ written
same = refl
