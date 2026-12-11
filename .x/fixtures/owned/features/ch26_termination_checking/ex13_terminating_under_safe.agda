{-# OPTIONS --safe #-}
-- feature: termination_checking/terminating_pragma
-- expect: reject
-- agda-error: Cannot use TERMINATING pragma with safe flag.
-- TERMINATING would let `loop : ⊥` through, so --safe forbids it.
module ch26_termination_checking.ex13_terminating_under_safe where

data ⊥ : Set where

{-# TERMINATING #-}
loop : ⊥
loop = loop
