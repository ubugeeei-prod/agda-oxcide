{-# OPTIONS --erasure #-}
-- feature: runtime_irrelevance/higher_order
-- expect: accept
-- Erased arguments may appear in higher-order function arguments too.
-- note: adapted from the Agda user manual (runtime-irrelevance), MIT license
module ch35_runtime_irrelevance.ex03_erased_fold where

open import Agda.Builtin.Nat

data Vec (A : Set) : @0 Nat → Set where
  []  : Vec A 0
  _∷_ : ∀ {@0 n} → A → Vec A n → Vec A (suc n)

foldl : {A : Set} (B : @0 Nat → Set)
      → (f : ∀ {@0 n} → B n → A → B (suc n))
      → (z : B 0)
      → ∀ {@0 n} → Vec A n → B n
foldl B f z []       = z
foldl B f z (x ∷ xs) = foldl (λ n → B (suc n)) (λ {n} → f {suc n}) (f z x) xs
