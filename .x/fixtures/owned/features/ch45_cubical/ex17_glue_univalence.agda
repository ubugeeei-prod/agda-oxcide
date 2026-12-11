{-# OPTIONS --cubical #-}
-- feature: cubical/glue
-- expect: accept
-- note: adapted from the Agda user manual (cubical), MIT license
module ch45_cubical.ex17_glue_univalence where

-- Glue types turn an equivalence into a path between types, and
-- transport along that path computes to the equivalence.

open import Agda.Builtin.Sigma
open import Agda.Builtin.Cubical.Glue using (isEquiv; equiv-proof; _≃_; primGlue)
open import ch45_cubical.ex01_path_basics
open import ch45_cubical.ex09_transport_and_j

idIsEquiv : (A : Set) → isEquiv (λ (x : A) → x)
equiv-proof (idIsEquiv A) y =
  (y , refl) , λ z i → z .snd (~ i) , λ j → z .snd (~ i ∨ j)

idEquiv : (A : Set) → A ≃ A
idEquiv A = (λ x → x) , idIsEquiv A

Glue : (A : Set) {φ : I} → Partial φ (Σ Set (λ T → T ≃ A)) → Set
Glue A Te = primGlue A (λ x → Te x .fst) (λ x → Te x .snd)

ua : {A B : Set} → A ≃ B → A ≡ B
ua {A} {B} e i = Glue B (λ { (i = i0) → A , e
                           ; (i = i1) → B , idEquiv B })

uaβ : {A B : Set} (e : A ≃ B) (x : A) → transport (ua e) x ≡ e .fst x
uaβ e x = transportRefl (e .fst x)
