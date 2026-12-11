{-# OPTIONS --without-K #-}
-- feature: without_k/pattern_matching
-- expect: accept
-- Constructor injectivity and disjointness remain available without K.
module ch32_without_k.ex07_injectivity where

open import Agda.Builtin.Nat
open import Agda.Builtin.Equality

data ⊥ : Set where

suc-injective : {m n : Nat} → suc m ≡ suc n → m ≡ n
suc-injective refl = refl

zero≢suc : {n : Nat} → zero ≡ suc n → ⊥
zero≢suc ()

sym : {A : Set} {x y : A} → x ≡ y → y ≡ x
sym refl = refl
