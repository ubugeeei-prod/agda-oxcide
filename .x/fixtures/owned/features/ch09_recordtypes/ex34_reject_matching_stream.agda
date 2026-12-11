{-# OPTIONS --guardedness #-}
-- feature: recordtypes/coinductive records
-- expect: reject
-- agda-error: Pattern matching on coinductive types is not allowed
module ch09_recordtypes.ex34_reject_matching_stream where

-- Coinductive records cannot be matched on.

record Stream (A : Set) : Set where
  coinductive
  constructor _::_
  field
    head : A
    tail : Stream A

first : {A : Set} → Stream A → A
first (x :: _) = x
