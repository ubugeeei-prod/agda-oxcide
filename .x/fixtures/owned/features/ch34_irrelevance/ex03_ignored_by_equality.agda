-- feature: irrelevance/irrelevant_functions
-- expect: accept
-- Two applications of an unknown function differing only in an irrelevant
-- argument are equal.
-- note: adapted from the Agda user manual (irrelevance), MIT license
module ch34_irrelevance.ex03_ignored_by_equality where

open import Agda.Builtin.Equality

postulate
  f : {A B : Set} → A → .B → A

proofIrr : {A : Set} {x y z : A} → f x y ≡ f x z
proofIrr = refl
