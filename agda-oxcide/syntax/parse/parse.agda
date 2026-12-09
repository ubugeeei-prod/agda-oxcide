{-# OPTIONS --safe --without-K #-}

module parse where

open import Agda.Builtin.Nat using (Nat; zero; suc; _+_)
open import Agda.Builtin.Equality using (_≡_; refl)

-- The first token of a line continues the current item, starts a sibling item,
-- or closes the block. Only its column and the block column decide.
data Layout : Set where
  continue sibling close : Layout

classify : (block column : Nat) → Layout
classify zero zero = sibling
classify zero (suc column) = continue
classify (suc block) zero = close
classify (suc block) (suc column) = classify block column

same-column-starts-sibling : (column : Nat) → classify column column ≡ sibling
same-column-starts-sibling zero = refl
same-column-starts-sibling (suc column) = same-column-starts-sibling column

deeper-column-continues : (block extra : Nat) →
  classify block (block + suc extra) ≡ continue
deeper-column-continues zero extra = refl
deeper-column-continues (suc block) extra = deeper-column-continues block extra

shallower-column-closes : (column extra : Nat) →
  classify (column + suc extra) column ≡ close
shallower-column-closes zero extra = refl
shallower-column-closes (suc column) extra = shallower-column-closes column extra

-- The three outcomes are exclusive: a sibling column is never a continuation.
data Empty : Set where

sibling-is-not-continue : sibling ≡ continue → Empty
sibling-is-not-continue ()

-- This models the column rule only. Token visibility inside parentheses,
-- explicit separators, and the parser's resource limits are covered by the
-- executable cases beside the implementation, not by these laws.
