-- feature: with_abstraction/technical_details
-- expect: accept
-- The generated helper's context is reordered so the scrutinee is typed;
-- earlier abstracted terms are generalised in the types of later ones.
-- note: adapted from the Agda user manual (with-abstraction), MIT license
module ch23_withabstraction.ex27_helper_translation where

postulate
  A   : Set
  _+_ : A → A → A
  T   : A → Set
  mkT : ∀ x → T x
  P   : ∀ x → T x → Set
  H   : ∀ x y → T (x + y) → Set

f₁ : (x y : A) (t : T (x + y)) → T (x + y)
f₁ x y t with x + y
f₁ x y t    | w = t

f₂ : (x y : A) (p : P y (mkT y)) → P y (mkT y)
f₂ x y p with mkT y
f₂ x y p    | w = p

f₃ : (x y : A) (t : T (x + y)) (h : H x y t) → T (x + y)
f₃ x y t h with x + y | h
f₃ x y t h    | w₁    | w₂ = mkT w₁

f₄ : (x y : A) (t : T (x + y)) → T (x + y)
f₄ x y t with x + y | t
f₄ x y t    | w₁    | w₂ = w₂
