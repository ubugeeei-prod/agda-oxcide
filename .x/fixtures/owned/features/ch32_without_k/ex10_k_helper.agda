-- feature: without_k/infective
-- expect: accept
-- A module checked with K (the default) that proves UIP; the next case
-- tries to import it.
module ch32_without_k.ex10_k_helper where

open import Agda.Builtin.Equality

uip : {A : Set} {x y : A} (p q : x ≡ y) → p ≡ q
uip refl refl = refl
