{-# OPTIONS --guardedness #-}
-- feature: recordtypes/coinductive records
-- expect: accept
-- note: Agda 2.8.0 reports the CoinductiveEtaRecord warning and keeps η-equality off.
module ch09_recordtypes.ex35_stream_eta_warning where

-- η-equality for coinductive records is not allowed, since it could make
-- Agda loop. An `eta-equality` directive is ignored with a warning.

record Stream (A : Set) : Set where
  coinductive
  eta-equality
  field
    head : A
    tail : Stream A
