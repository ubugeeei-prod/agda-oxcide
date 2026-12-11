{-# OPTIONS --guardedness #-}
-- feature: coinduction/coinductive-constructors
-- expect: accept
-- note: adapted from the Agda user manual (coinduction), MIT license
module ch42_coinduction.ex07_named_cons_on_rhs where

-- A coinductive record may name a constructor. It builds values on the
-- right-hand side, and the fields still work as postfix projections.

open import Agda.Builtin.List

record Stream (A : Set) : Set where
  coinductive
  constructor cons
  field
    hd : A
    tl : Stream A

open Stream public

prepend : {A : Set} → List A → Stream A → Stream A
prepend []       s = s
prepend (a ∷ as) s = cons a (prepend as s)

third : {A : Set} → Stream A → A
third s = s .tl .tl .hd
