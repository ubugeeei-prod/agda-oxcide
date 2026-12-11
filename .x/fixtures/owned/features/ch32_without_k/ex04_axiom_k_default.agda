-- feature: without_k/with_k
-- expect: accept
-- Without the option (that is, with the default --with-K), K is definable.
module ch32_without_k.ex04_axiom_k_default where

open import Agda.Builtin.Equality

K : {A : Set} {x : A} (P : x ≡ x → Set) →
    P refl → (x≡x : x ≡ x) → P x≡x
K P p refl = p
