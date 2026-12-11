-- feature: positivity_checking/polarity_pragma
-- expect: accept
-- note: Polarity pragmas are trusted: with a postulated function space
-- note: wrongly declared strictly positive, ⊥ becomes provable. This is why
-- note: they are forbidden under --safe (see the next case).
-- note: adapted from the Agda user manual (positivity-checking), MIT license
module ch27_positivity_checking.ex27_polarity_false_proof where

postulate
  _⇒_    : Set → Set → Set
  lambda : {A B : Set} → (A → B) → A ⇒ B
  apply  : {A B : Set} → A ⇒ B → A → B

{-# POLARITY _⇒_ ++ #-}

data ⊥ : Set where

data D : Set where
  c : D ⇒ ⊥ → D

not-inhabited : D → ⊥
not-inhabited (c f) = apply f (c f)

d : D
d = c (lambda not-inhabited)

bad : ⊥
bad = not-inhabited d
