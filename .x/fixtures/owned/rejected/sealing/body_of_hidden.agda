-- Pinned Agda 2.8.0 rejects this module with [UnequalTerms].

module body_of_hidden where

open import Agda.Builtin.Equality
open import seals.sealed

-- An importer outside an unfolding block does not see an opaque body.
leak : hidden ≡ 2
leak = refl
