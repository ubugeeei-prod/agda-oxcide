-- Pinned Agda 2.8.0 rejects this module with [TerminationIssue].

-- Only a coinductive projection makes the sizes after it usable; the
-- projection of a record without eta that is not coinductive does not.
{-# OPTIONS --sized-types #-}
module noncoinductive_projection where

open import Agda.Builtin.Size

record R (i : Size) : Set where
  inductive
  no-eta-equality
  field out : (j : Size< i) → R j
open R

f : ∀ i → R i
f i .out j = f j
