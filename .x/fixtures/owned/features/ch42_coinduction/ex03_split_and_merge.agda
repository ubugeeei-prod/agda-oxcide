{-# OPTIONS --guardedness #-}
-- feature: coinduction/coinductive-records
-- expect: accept
-- note: adapted from the Agda user manual (coinduction), MIT license
module ch42_coinduction.ex03_split_and_merge where

-- Corecursive functions may consume a stream through its projections,
-- as `evens` does, and may destructure an inductive pair, as `merge` does.

open import ch42_coinduction.ex01_copattern_stream

record Pair (A B : Set) : Set where
  constructor _,_
  field
    fst : A
    snd : B

evens : {A : Set} → Stream A → Stream A
hd (evens xs) = hd xs
tl (evens xs) = evens (tl (tl xs))

odds : {A : Set} → Stream A → Stream A
odds xs = evens (tl xs)

split : {A : Set} → Stream A → Pair (Stream A) (Stream A)
split xs = evens xs , odds xs

merge : {A : Set} → Pair (Stream A) (Stream A) → Stream A
hd (merge (xs , ys)) = hd xs
tl (merge (xs , ys)) = merge (ys , tl xs)
