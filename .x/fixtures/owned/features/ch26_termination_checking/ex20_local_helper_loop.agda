-- feature: termination_checking/where_blocks
-- expect: reject
-- agda-error: [TerminationIssue]
-- A call through a local `where` helper is checked like any other call.
module ch26_termination_checking.ex20_local_helper_loop where

open import Agda.Builtin.Nat

data ⊥ : Set where

outer : Nat → ⊥
outer n = helper
  where
    helper : ⊥
    helper = outer (suc n)
