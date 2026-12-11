-- An importer that unfolds seals.sealed.hidden inside its own opaque block.

module seals.unfolds where

open import Agda.Builtin.Equality
open import seals.sealed

opaque
  unfolding hidden

  hidden-is-two : hidden ≡ 2
  hidden-is-two = refl
