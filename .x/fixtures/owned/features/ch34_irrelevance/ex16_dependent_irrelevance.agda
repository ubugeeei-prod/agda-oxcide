-- feature: irrelevance/dependent_functions
-- expect: accept
-- A dependent irrelevant function type gives the eliminator for Squash;
-- every binder form may be dotted.
-- note: adapted from the Agda user manual (irrelevance), MIT license
module ch34_irrelevance.ex16_dependent_irrelevance where

record Squash (A : Set) : Set where
  constructor squash
  field
    .unsquash : A

elim-Squash : {A : Set} (P : Squash A → Set)
              (ih : .(a : A) → P (squash a)) →
              (a⁻ : Squash A) → P a⁻
elim-Squash P ih (squash a) = ih a

postulate
  A B : Set
  f₁ : .(x y : A) → B
  f₂ : .{x y z : A} → B
  f₃ : .(xs {ys zs} : A) → B
  f₄ : ∀ (x : A) .(y : A) → B
  f₅ : .{{x : A}} → B
