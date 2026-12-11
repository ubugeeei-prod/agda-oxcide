-- feature: recordtypes/record update
-- expect: accept
-- note: adapted from the Agda user manual (record-types.lagda.rst), MIT license
-- note: Copyright (c) 2005-2025 remains with the authors.
module ch09_recordtypes.ex19_recordupdate where

-- `record old { … }` copies `old` and replaces the listed fields. The
-- same update can be written by building from the record module.

open import Agda.Builtin.Equality
open import Agda.Builtin.Nat

record Triple : Set where
  field
    a b c : Nat

old : Triple
old = record { a = 1 ; b = 2 ; c = 3 }

new : Triple
new = record old { a = 0 ; c = 5 }

new′ : Triple
new′ = record { Triple old ; a = 0 ; c = 5 }

normalised : new ≡ record { a = 0 ; b = 2 ; c = 5 }
normalised = refl

agree : new ≡ new′
agree = refl
