-- feature: generalization_of_declared_variables/overview
-- expect: accept
module ch22_generalization_of_declared_variables.ex04_submodule_telescope where

-- Module telescopes are generalized too: `Lists` gets a hidden parameter
-- `A`, which is explicit only through its visible parameter `default`.

open import Agda.Builtin.Nat
open import Agda.Builtin.List

variable
  A : Set

module Lists (default : A) where
  headOr : List A → A
  headOr []      = default
  headOr (x ∷ _) = x

first : Nat
first = Lists.headOr 0 (5 ∷ [])
