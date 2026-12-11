{-# OPTIONS --guardedness #-}
-- feature: letandwhere/let binding record patterns
-- expect: reject
-- agda-error: Pattern matching on coinductive types is not allowed
module ch10_letandwhere.ex08_reject_letbinding_infinite_recordtype where

-- Let-bound record patterns are not allowed for coinductive records.

open import Agda.Builtin.Nat

record Stream : Set where
  coinductive
  constructor _∷_
  field
    head : Nat
    tail : Stream

first : Stream → Nat
first s = let (x ∷ xs) = s in x
