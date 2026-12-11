-- Pinned Agda 2.8.0 rejects this module with [UnequalTerms].

module unfolded_elsewhere where

open import Agda.Builtin.Equality
open import seals.unfolds
open import seals.sealed

-- seals.unfolds was checked first and unfolded hidden in its own block. The
-- shared copy of seals.sealed must be sealed again for this module.
leak : hidden ≡ 2
leak = refl
