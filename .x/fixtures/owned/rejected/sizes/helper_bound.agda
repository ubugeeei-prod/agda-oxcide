-- Pinned Agda 2.8.0 rejects this module with [TerminationIssue].

-- A where-function takes the size bounds of its parent as plain
-- arguments, which witness no decrease.
{-# OPTIONS --sized-types #-}
module helper_bound where

open import Agda.Builtin.Size

data Acc (i : Size) : Set where
  acc : ((j : Size< i) → Acc j) → Acc i

wf : ∀ i → (j : Size< i) → Acc j
wf i j = acc go
  where
  go : (k : Size< j) → Acc k
  go k = wf j k
