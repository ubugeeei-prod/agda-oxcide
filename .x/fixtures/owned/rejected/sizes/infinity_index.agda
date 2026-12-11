-- Pinned Agda 2.8.0 rejects this module with [TerminationIssue].

-- Matching c : D ∞ makes the first pattern the dot pattern ∞. A size
-- below the record's size is then compared with ∞, which Agda's
-- termination checker cannot see a variable below.
{-# OPTIONS --sized-types --no-guardedness #-}
module infinity_index where

open import Agda.Builtin.Size

data D : Size → Set where
  c : D ∞
  d : ∀ {i} → D i

record S (i : Size) : Set where
  coinductive
  field force : ∀ {j : Size< i} → S j
open S

g : ∀ i → D i → S i
g .∞ c .force {j} = g j d
g i d .force {j} = g j d
