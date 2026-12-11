{-# OPTIONS --erasure #-}
-- feature: runtime_irrelevance/without_k
-- expect: accept
-- With K (the default), the single valid `refl` case may be matched even
-- though the proof is erased.
module ch35_runtime_irrelevance.ex17_erased_match_k where

open import Agda.Builtin.Equality

transport : {A : Set} (P : A → Set) {x y : A} → @0 x ≡ y → P x → P y
transport P refl p = p
