{-# OPTIONS --cubical-compatible #-}
-- feature: cubical-compatible/option
-- expect: accept
module ch46_cubical_compatible.ex01_compatible_library where

-- A module checked with --cubical-compatible. Agda generates the
-- support code that Cubical Agda needs for its definitions. Later cases
-- import it.

open import Agda.Builtin.Equality

data Parity : Set where
  even odd : Parity

flip : Parity → Parity
flip even = odd
flip odd  = even

flipFlip : (p : Parity) → flip (flip p) ≡ p
flipFlip even = refl
flipFlip odd  = refl
