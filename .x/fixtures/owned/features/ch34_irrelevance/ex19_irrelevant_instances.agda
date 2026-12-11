-- feature: irrelevance/instance_arguments
-- expect: accept
-- Irrelevant instance arguments need not have a unique solution.
-- note: adapted from the Agda user manual (irrelevance), MIT license
module ch34_irrelevance.ex19_irrelevant_instances where

open import Agda.Builtin.Nat

data ⊥ : Set where

record ⊤ : Set where
  instance constructor tt

NonZero : Nat → Set
NonZero zero    = ⊥
NonZero (suc _) = ⊤

pred′ : (n : Nat) .{{_ : NonZero n}} → Nat
pred′ zero {{}}
pred′ (suc n) = n

find-nonzero : (n : Nat) {{x y : NonZero n}} → Nat
find-nonzero n = pred′ n
