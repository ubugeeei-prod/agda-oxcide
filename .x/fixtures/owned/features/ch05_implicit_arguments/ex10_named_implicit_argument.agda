-- feature: implicit_arguments/named arguments
-- expect: accept
module ch05_implicit_arguments.ex10_named_implicit_argument
  (A : Set) (C : A → Set) where

-- An implicit argument can be given by name, skipping the ones before it.

open import Agda.Builtin.Equality

subst : {X : Set} (P : X → Set) {x y : X} → x ≡ y → P x → P y
subst P refl px = px

module _ (x e : A) (eq : x ≡ e) (cx : C x) where
  ce : C e
  ce = subst C {y = e} eq cx
