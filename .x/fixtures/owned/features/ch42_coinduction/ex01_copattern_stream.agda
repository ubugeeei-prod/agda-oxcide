{-# OPTIONS --guardedness #-}
-- feature: coinduction/coinductive-records
-- expect: accept
module ch42_coinduction.ex01_copattern_stream where

-- A coinductive record needs no constructor. Copattern clauses define
-- each field of a stream, and the recursive call sits under `tl`.

record Stream (A : Set) : Set where
  coinductive
  field
    hd : A
    tl : Stream A

open Stream public

repeat : {A : Set} → A → Stream A
hd (repeat a) = a
tl (repeat a) = repeat a
