-- Pinned Agda 2.8.0 rejects this module with [DuplicateBuiltinBinding].

module rebound_bool_bottom where

-- Rebinding BOOL would make the builtin comparison of numbers compute
-- constructors of another datatype, and prove false.
open import Agda.Builtin.Nat
open import Agda.Builtin.Bool
open import Agda.Builtin.Equality

data B : Set where
  t f : B

{-# BUILTIN BOOL B #-}
{-# BUILTIN TRUE t #-}
{-# BUILTIN FALSE f #-}

data ⊥ : Set where

pick : Bool → Nat
pick false = 0
pick true = 1

back : (b : Bool) → pick b ≡ 0 → b ≡ false
back false refl = refl
back true ()

absurd : (0 == 0) ≡ false → ⊥
absurd ()

bottom : ⊥
bottom = absurd (back (0 == 0) refl)
