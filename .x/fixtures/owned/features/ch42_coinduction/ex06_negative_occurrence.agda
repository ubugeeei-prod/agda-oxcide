{-# OPTIONS --guardedness #-}
-- feature: coinduction/coinductive-records
-- expect: reject
-- agda-error: Machine is not strictly positive
module ch42_coinduction.ex06_negative_occurrence where

-- Coinductive records are subject to the same positivity check as
-- inductive types: the record may not occur left of an arrow.

record Machine : Set where
  coinductive
  field
    step : Machine → Machine
