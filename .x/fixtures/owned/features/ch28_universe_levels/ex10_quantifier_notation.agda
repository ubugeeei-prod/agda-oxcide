-- feature: universe_levels/forall_notation
-- expect: accept
-- `∀ {n m}` infers that `n` and `m` are levels from their use in `Set n`.
-- note: adapted from the Agda user manual (universe-levels), MIT license
module ch28_universe_levels.ex10_quantifier_notation where

open import Agda.Primitive

data List {n : Level} (A : Set n) : Set n where
  []   : List A
  _::_ : A → List A → List A

map : ∀ {n m} {A : Set n} {B : Set m} → (A → B) → List A → List B
map f []        = []
map f (x :: xs) = f x :: map f xs

map′ : {n m : Level} {A : Set n} {B : Set m} → (A → B) → List A → List B
map′ = map
