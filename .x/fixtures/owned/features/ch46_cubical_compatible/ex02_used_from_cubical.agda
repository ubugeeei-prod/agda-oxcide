{-# OPTIONS --cubical #-}
-- feature: cubical-compatible/import
-- expect: accept
module ch46_cubical_compatible.ex02_used_from_cubical where

-- A --cubical module may import a --cubical-compatible one and match on
-- its data to build paths.

open import Agda.Builtin.Cubical.Path
open import ch46_cubical_compatible.ex01_compatible_library

flipPath : (p : Parity) → flip (flip p) ≡ p
flipPath even = λ _ → even
flipPath odd  = λ _ → odd
