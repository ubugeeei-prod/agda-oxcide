{-# OPTIONS --erasure --without-K #-}
-- feature: runtime_irrelevance/without_k
-- expect: reject
-- agda-error: [SplitError.ErasedDatatype.NoK]
-- With --without-K, matching an erased equality proof on `refl` is not
-- allowed: the constructor's type is indexed.
module ch35_runtime_irrelevance.ex16_erased_match_without_k where

open import Agda.Builtin.Equality

transport : {A : Set} (P : A → Set) {x y : A} → @0 x ≡ y → P x → P y
transport P refl p = p
