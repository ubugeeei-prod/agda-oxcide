{-# OPTIONS --cubical #-}
-- feature: cubical/transport
-- expect: accept
-- note: adapted from the Agda user manual (cubical), MIT license
module ch45_cubical.ex09_transport_and_j where

-- `transp A r a` moves `a` along the type line `A` and is the identity
-- where `r = i1`. Transport and the path eliminator J follow, and J's
-- computation rule holds only up to a path.

open import ch45_cubical.ex01_path_basics

transport : {ℓ : Level} {A B : Set ℓ} → A ≡ B → A → B
transport p a = transp (λ i → p i) i0 a

J : {ℓ : Level} {A : Set ℓ} {x : A} (P : (y : A) → x ≡ y → Set ℓ)
    (d : P x refl) {y : A} (p : x ≡ y) → P y p
J P d p = transport (λ i → P (p i) (λ j → p (i ∧ j))) d

transportRefl : {ℓ : Level} {A : Set ℓ} (x : A) → transport refl x ≡ x
transportRefl {A = A} x i = transp (λ _ → A) i x

JRefl : {ℓ : Level} {A : Set ℓ} {x : A} (P : (y : A) → x ≡ y → Set ℓ)
        (d : P x refl) → J P d refl ≡ d
JRefl P d = transportRefl d
