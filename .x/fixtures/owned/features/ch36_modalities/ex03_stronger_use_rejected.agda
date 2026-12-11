-- feature: modalities/ordering
-- expect: reject
-- agda-error: [VariableIsIrrelevant]
-- An irrelevant variable cannot be used relevantly; `@irr` is the same
-- modality as a dot.
module ch36_modalities.ex03_stronger_use_rejected where

open import Agda.Builtin.Nat

leak : @irr Nat → Nat
leak n = n
