{-# OPTIONS --safe --allow-exec #-}
-- feature: safe_agda/allow_exec
-- expect: reject
-- agda-error: --allow-exec
-- --allow-exec allows system calls during type checking.
module ch33_safe_agda.ex20_allow_exec where

data Unit : Set where
  unit : Unit
