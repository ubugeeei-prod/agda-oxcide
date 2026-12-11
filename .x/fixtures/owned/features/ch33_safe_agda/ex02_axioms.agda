{-# OPTIONS --safe #-}
-- feature: safe_agda/postulate
-- expect: reject
-- agda-error: Cannot postulate absurd with safe flag
-- note: A postulate can assume any axiom, including ⊥, so --safe forbids
-- note: postulates.
module ch33_safe_agda.ex02_axioms where

data ⊥ : Set where

postulate
  absurd : ⊥
