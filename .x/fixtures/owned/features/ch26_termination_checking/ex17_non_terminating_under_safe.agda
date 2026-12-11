{-# OPTIONS --safe #-}
-- feature: termination_checking/non_terminating_pragma
-- expect: reject
-- agda-error: Cannot use NON_TERMINATING pragma with safe flag.
-- NON_TERMINATING is also forbidden under --safe.
module ch26_termination_checking.ex17_non_terminating_under_safe where

data ⊥ : Set where

{-# NON_TERMINATING #-}
loop : ⊥
loop = loop
