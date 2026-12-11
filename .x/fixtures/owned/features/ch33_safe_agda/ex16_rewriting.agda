{-# OPTIONS --safe --rewriting #-}
-- feature: safe_agda/rewriting
-- expect: reject
-- agda-error: --rewriting
-- --rewriting turns any equation into a definitional one.
module ch33_safe_agda.ex16_rewriting where

data Unit : Set where
  unit : Unit
