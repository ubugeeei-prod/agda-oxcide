{-# OPTIONS --guardedness #-}
-- feature: coinduction/coinductive-constructors
-- expect: accept
-- note: adapted from the Agda user manual (coinduction), MIT license
module ch42_coinduction.ex10_copattern_cycle where

-- The productive spelling of `cycle` uses postfix copatterns.

open import ch42_coinduction.ex07_named_cons_on_rhs

cycle : {A : Set} → A → Stream A
cycle a .hd = a
cycle a .tl = cycle a
