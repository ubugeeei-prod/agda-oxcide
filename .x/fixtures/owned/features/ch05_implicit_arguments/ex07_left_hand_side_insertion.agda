-- feature: implicit_arguments/insertion
-- expect: accept
-- note: adapted from the Agda user manual (implicit-arguments.lagda.rst), MIT license
-- note: Copyright (c) 2005-2025 remains with the authors.
module ch05_implicit_arguments.ex07_left_hand_side_insertion
  (A : Set) (C : A → Set) where

-- Implicit arguments are inserted eagerly in left-hand sides: `implicit`
-- binds `{x} {y}` even though the clause does not mention them. Without a
-- signature nothing is inserted, so `unsigned` keeps the hidden binders.

open import Agda.Builtin.Equality

subst : {X : Set} (P : X → Set) {x y : X} → x ≡ y → P x → P y
subst P refl px = px

Transport : Set
Transport = {x y : A} → x ≡ y → C x → C y

implicit : Transport
implicit = subst C

bound : Transport
bound {x} {y} = subst C {_} {_}

unsigned = subst C

-- The comparisons fix the type to `Transport`, so the operands are not
-- themselves applied to fresh implicit arguments.
same : _≡_ {A = Transport} implicit bound
same = refl

same′ : _≡_ {A = Transport} bound unsigned
same′ = refl
