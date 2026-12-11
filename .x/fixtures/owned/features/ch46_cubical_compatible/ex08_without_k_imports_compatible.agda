{-# OPTIONS --without-K #-}
-- feature: cubical-compatible/coinfective
-- expect: accept
module ch46_cubical_compatible.ex08_without_k_imports_compatible where

-- The option is coinfective: a module without it may import a module
-- that has it.

open import ch46_cubical_compatible.ex01_compatible_library

twice : Parity → Parity
twice p = flip (flip p)
