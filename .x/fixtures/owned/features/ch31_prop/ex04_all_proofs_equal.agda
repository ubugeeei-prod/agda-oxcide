{-# OPTIONS --prop #-}
-- feature: prop/definitional_irrelevance
-- expect: accept
-- All elements of a Prop are definitionally equal, so every application of
-- `absurd` to some proof is the same.
-- note: adapted from the Agda user manual (prop), MIT license
module ch31_prop.ex04_all_proofs_equal where

open import Agda.Builtin.Equality

data ⊥ : Prop where

absurd : (A : Set) → ⊥ → A
absurd A ()

only-one-absurdity : {A : Set} → (p q : ⊥) → absurd A p ≡ absurd A q
only-one-absurdity p q = refl

record Box (P : Prop) : Set where
  constructor box
  field unbox : P

boxes-equal : {P : Prop} (x y : Box P) → x ≡ y
boxes-equal x y = refl
