{-# OPTIONS --safe #-}
-- feature: postulates/consistency
-- expect: reject
-- agda-error: Cannot postulate bottom with safe flag
module ch12_postulates.ex07_reject_assumption_under_safe where

-- Postulates are forbidden in Safe Agda.

data False : Set where

postulate bottom : False
