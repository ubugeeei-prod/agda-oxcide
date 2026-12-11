-- feature: modalities/positional
-- expect: reject
-- agda-error: [VariableIsIrrelevant]
-- Without --irrelevant-projections, irrelevance has no boxed unboxing, so
-- the same definition is rejected.
module ch36_modalities.ex05_positional_projections_off where

module M (@irr A : Set) where
  @irr B : Set
  B = A
