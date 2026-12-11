{-# OPTIONS --guardedness #-}
-- feature: coinduction/productivity
-- expect: reject
-- agda-error: Termination checking failed for the following functions:
module ch42_coinduction.ex05_unproductive_copattern where

-- A copattern guards only calls that appear directly under it. Projecting
-- the recursive call first, as `tl (stall a)` does, never produces a head.

open import ch42_coinduction.ex01_copattern_stream

stall : {A : Set} → A → Stream A
hd (stall a) = a
tl (stall a) = tl (stall a)
