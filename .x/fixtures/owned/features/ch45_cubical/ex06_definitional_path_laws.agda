{-# OPTIONS --cubical #-}
-- feature: cubical/interval-and-paths
-- expect: accept
-- note: adapted from the Agda user manual (cubical), MIT license
module ch45_cubical.ex06_definitional_path_laws where

-- Because paths compute like functions, these laws hold by `refl`.

open import ch45_cubical.ex01_path_basics

symInvolutive : {A : Set} {x y : A} (p : x ≡ y) → sym (sym p) ≡ p
symInvolutive p = refl

congId : {A : Set} {x y : A} (p : x ≡ y) → cong (λ a → a) p ≡ p
congId p = refl

congComp : {A B C : Set} (f : A → B) (g : B → C) {x y : A} (p : x ≡ y) →
           cong (λ a → g (f a)) p ≡ cong g (cong f p)
congComp f g p = refl
