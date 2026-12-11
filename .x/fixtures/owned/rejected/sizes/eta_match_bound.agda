-- Pinned Agda 2.8.0 rejects this module with [TerminationIssue].

-- A size bound by the constructor pattern of a record with eta is not
-- usable.
{-# OPTIONS --sized-types #-}
module eta_match_bound where

open import Agda.Builtin.Size

record ⊤ : Set where

record Below (i : Size) : Set where
  constructor below
  field j : Size< i

postulate
  any : ∀ i → Below i

f : ∀ i → Below i → ⊤
f i (below j) = f j (any j)
