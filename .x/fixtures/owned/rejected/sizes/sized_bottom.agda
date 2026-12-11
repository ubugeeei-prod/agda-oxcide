-- Pinned Agda 2.8.0 rejects this module with [TerminationIssue].

-- A plain function argument j : Size< i does not count as below i: Agda
-- uses the bound only for a size bound under a constructor pattern or
-- after a coinductive projection. Counting it would derive ⊥ through
-- ∞ : Size< ∞.
{-# OPTIONS --sized-types #-}
module sized_bottom where

open import Agda.Builtin.Size

data ⊥ : Set where

data Acc (i : Size) : Set where
  acc : ((j : Size< i) → Acc j) → Acc i

wf : ∀ i → (j : Size< i) → Acc j
wf i j = acc (wf j)

stuck : Acc ∞ → ⊥
stuck (acc f) = stuck (f ∞)

absurd : ⊥
absurd = stuck (wf (↑ ∞) ∞)
