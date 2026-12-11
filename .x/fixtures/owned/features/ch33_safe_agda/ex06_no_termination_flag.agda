{-# OPTIONS --safe --no-termination-check #-}
-- feature: safe_agda/no_termination_check
-- expect: reject
-- agda-error: --no-termination-check
-- --no-termination-check would give loops any type.
module ch33_safe_agda.ex06_no_termination_flag where

data ⊥ : Set where

loop : ⊥
loop = loop
