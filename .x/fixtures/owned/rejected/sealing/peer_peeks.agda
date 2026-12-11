-- Pinned Agda 2.8.0 rejects this module with [UnequalTerms].

module peer_peeks where

open import Agda.Builtin.Equality
open import seals.sealed

-- An abstract block of another module does not see the body either.
abstract
  peek : secret ≡ 1
  peek = refl
