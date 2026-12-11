{-# OPTIONS --guardedness #-}
-- feature: coinduction/coinductive-constructors
-- expect: accept
-- note: adapted from the Agda user manual (coinduction), MIT license
module ch42_coinduction.ex11_copattern_lambda where

-- A pattern lambda may define a coinductive value by copatterns. The
-- recursive call inside its `.tl` clause is guarded.

open import ch42_coinduction.ex07_named_cons_on_rhs

cycle : {A : Set} → A → Stream A
cycle a = λ where
  .hd → a
  .tl → cycle a
