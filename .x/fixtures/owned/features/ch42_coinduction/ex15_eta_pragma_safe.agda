{-# OPTIONS --guardedness --safe #-}
-- feature: coinduction/eta-pragma
-- expect: reject
-- agda-error: Cannot use ETA pragma with safe flag.
module ch42_coinduction.ex15_eta_pragma_safe where

-- The ETA pragma is unsafe, so --safe rejects it.

record Delay (A : Set) : Set where
  coinductive
  constructor later
  field
    force : A

{-# ETA Delay #-}
