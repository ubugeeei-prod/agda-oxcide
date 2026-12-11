{-# OPTIONS --cubical #-}
-- feature: cubical/interval-and-paths
-- expect: accept
-- note: adapted from the Agda user manual (cubical), MIT license
module ch45_cubical.ex01_path_basics where

-- A path is a function out of the interval `I`. Paths are built by
-- lambda abstraction over an interval variable and used by application.
-- Later cases in this chapter import these definitions.

open import Agda.Primitive public
open import Agda.Primitive.Cubical public
  renaming (primIMin to _∧_; primIMax to _∨_; primINeg to ~_;
            primHComp to hcomp; primTransp to transp; itIsOne to 1=1)
open import Agda.Builtin.Cubical.Path public

Path : {ℓ : Level} (A : Set ℓ) → A → A → Set ℓ
Path A a b = PathP (λ _ → A) a b

refl : {ℓ : Level} {A : Set ℓ} {x : A} → x ≡ x
refl {x = x} = λ i → x

sym : {ℓ : Level} {A : Set ℓ} {x y : A} → x ≡ y → y ≡ x
sym p = λ i → p (~ i)

cong : {ℓ ℓ′ : Level} {A : Set ℓ} {B : A → Set ℓ′} {x y : A}
       (f : (a : A) → B a) (p : x ≡ y) → PathP (λ i → B (p i)) (f x) (f y)
cong f p i = f (p i)

Square : {ℓ : Level} {A : Set ℓ} {x0 x1 y0 y1 : A} →
         x0 ≡ x1 → y0 ≡ y1 → x0 ≡ y0 → x1 ≡ y1 → Set ℓ
Square p q r s = PathP (λ i → p i ≡ q i) r s
