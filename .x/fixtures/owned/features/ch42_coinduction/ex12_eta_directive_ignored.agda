{-# OPTIONS --guardedness #-}
-- feature: coinduction/eta-pragma
-- expect: accept
-- note: Agda reports the CoinductiveEtaRecord warning and ignores the directive.
module ch42_coinduction.ex12_eta_directive_ignored where

-- Agda does not switch on eta-equality for a coinductive record, even
-- when asked: eta expansion of a coinductive value need not terminate.

record Loop : Set where
  coinductive
  eta-equality
  field
    force : Loop
