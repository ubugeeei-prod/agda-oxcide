{-# OPTIONS --cubical #-}
-- feature: cubical/higher-inductive-types
-- expect: accept
-- note: adapted from the Agda user manual (cubical), MIT license
module ch45_cubical.ex20_propositional_truncation where

-- A higher inductive type may be parameterised and recursive. The path
-- constructor `squash` makes any two elements equal.

open import ch45_cubical.ex01_path_basics

data ∥_∥ (A : Set) : Set where
  ∣_∣    : A → ∥ A ∥
  squash : (x y : ∥ A ∥) → x ≡ y

isProp : Set → Set
isProp A = (x y : A) → x ≡ y

recPropTrunc : {A P : Set} → isProp P → (A → P) → ∥ A ∥ → P
recPropTrunc Pprop f ∣ x ∣          = f x
recPropTrunc Pprop f (squash x y i) =
  Pprop (recPropTrunc Pprop f x) (recPropTrunc Pprop f y) i
