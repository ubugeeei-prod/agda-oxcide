{-# OPTIONS --without-K --with-K #-}
-- feature: without_k/with_k
-- expect: accept
-- --with-K overrides an earlier --without-K, restoring K.
module ch32_without_k.ex08_k_flag_overrides where

open import Agda.Builtin.Equality

K : {A : Set} {x : A} (P : x ≡ x → Set) →
    P refl → (x≡x : x ≡ x) → P x≡x
K P p refl = p
