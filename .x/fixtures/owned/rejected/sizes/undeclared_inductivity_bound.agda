-- Pinned Agda 2.8.0 rejects this module with [TerminationIssue].

-- A record without eta that is not declared inductive counts as possibly
-- coinductive: a size bound by its constructor pattern is not usable.
{-# OPTIONS --sized-types #-}
module undeclared_inductivity_bound where

open import Agda.Builtin.Size

record ⊤ : Set where

record Below (i : Size) : Set where
  no-eta-equality
  pattern
  constructor below
  field j : Size< i

postulate
  any : ∀ i → Below i

f : ∀ i → Below i → ⊤
f i (below j) = f j (any j)
