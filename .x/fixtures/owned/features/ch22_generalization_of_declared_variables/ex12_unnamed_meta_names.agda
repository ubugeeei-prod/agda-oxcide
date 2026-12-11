-- feature: generalization_of_declared_variables/naming_of_nested_variables
-- expect: accept
-- note: adapted from the Agda user manual (generalization-of-declared-variables), MIT license
module ch22_generalization_of_declared_variables.ex12_unnamed_meta_names where

-- Metas left in a variable's type are named after the argument label
-- (`v.A`) or their position among unnamed ones (`v.2`).

open import Agda.Builtin.Nat

variable
  A : Set
  n : Nat

postulate
  V : (A : Set) → Nat → Set
  P : V A n → Set

variable
  v : V _ _

postulate
  thm : P v

-- Here the generalized arguments are filled by position.
used : (w : V Nat 3) → P w
used w = thm {_} {_} {w}
