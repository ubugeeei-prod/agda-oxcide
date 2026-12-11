-- Pinned Agda 2.8.0 rejects this module with [UnequalTerms].

module body_of_secret where

open import Agda.Builtin.Equality
open import seals.sealed

-- An importer does not see the body of an abstract definition.
leak : secret ≡ 1
leak = refl
