{-# OPTIONS --safe #-}
-- feature: safe_agda/eta_pragma
-- expect: reject
-- agda-error: Cannot use ETA pragma with safe flag.
-- ETA can force eta-equality on an unguarded recursive record, which can
-- make Agda loop.
module ch33_safe_agda.ex11_eta_pragma where

record R : Set where
  inductive
  constructor wrap
  field unwrap : R

{-# ETA R #-}
