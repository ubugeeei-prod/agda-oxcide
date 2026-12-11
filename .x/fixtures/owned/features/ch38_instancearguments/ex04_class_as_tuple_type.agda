-- feature: instance_arguments/type_classes
-- expect: accept
-- A record plays the role of a type class; `open R {{...}}` turns its
-- fields into functions taking an instance argument. Instances may also
-- be defined by copatterns.
module ch38_instancearguments.ex04_class_as_tuple_type where

open import Agda.Builtin.List

record Monoid {a} (A : Set a) : Set a where
  field
    mempty : A
    _<>_   : A → A → A

open Monoid {{...}} public

_++_ : ∀ {a} {A : Set a} → List A → List A → List A
[]       ++ ys = ys
(x ∷ xs) ++ ys = x ∷ (xs ++ ys)

instance
  ListMonoid : ∀ {a} {A : Set a} → Monoid (List A)
  mempty {{ListMonoid}} = []
  _<>_   {{ListMonoid}} xs ys = xs ++ ys

mconcat : ∀ {a} {A : Set a} → {{Monoid A}} → List A → A
mconcat []       = mempty
mconcat (x ∷ xs) = x <> mconcat xs
