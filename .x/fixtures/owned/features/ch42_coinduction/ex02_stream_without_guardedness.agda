-- feature: coinduction/coinductive-records
-- expect: reject
-- agda-error: Termination checking failed for the following functions:
module ch42_coinduction.ex02_stream_without_guardedness where

-- Without --guardedness, a copattern under a coinductive field does not
-- count as guarding, so the corecursive call fails termination checking.

record Stream (A : Set) : Set where
  coinductive
  field
    hd : A
    tl : Stream A

open Stream

repeat : {A : Set} → A → Stream A
hd (repeat a) = a
tl (repeat a) = repeat a
