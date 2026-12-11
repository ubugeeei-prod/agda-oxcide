-- feature: termination_checking/with_functions
-- expect: reject
-- agda-error: [TerminationIssue]
-- A with-clause that recurses on the original, unsplit argument loops.
module ch26_termination_checking.ex24_withclause_loop where

open import Agda.Builtin.Bool
open import Agda.Builtin.List

data ⊥ : Set where

spin : List Bool → ⊥
spin xs with xs
... | []    = spin xs
... | b ∷ _ = spin xs
