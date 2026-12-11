-- Pinned Agda 2.8.0 rejects this module with [UnsolvedConstraints].

module sealed_bottom where

open import Agda.Builtin.Equality
open import Agda.Builtin.Nat

data ⊥ : Set where

opaque
  hidden : Nat
  hidden = 2

-- A sealed name is rigid for conversion, but not for unification: treating
-- hidden ≟ 2 as a constructor clash would refute an equation that an
-- unfolding block proves.
refute : hidden ≡ 2 → ⊥
refute ()

opaque
  unfolding hidden

  holds : hidden ≡ 2
  holds = refl

bottom : ⊥
bottom = refute holds
