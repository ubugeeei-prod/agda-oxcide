{-# OPTIONS --guardedness #-}
-- feature: coinduction/coinductive-constructors
-- expect: reject
-- agda-error: Pattern matching on coinductive types is not allowed
module ch42_coinduction.ex08_match_on_cons where

-- The constructor of a coinductive record cannot be matched against.
-- Matching would force an infinite object to be fully evaluated.

open import ch42_coinduction.ex07_named_cons_on_rhs

second : {A : Set} → Stream A → A
second (cons _ (cons x _)) = x
