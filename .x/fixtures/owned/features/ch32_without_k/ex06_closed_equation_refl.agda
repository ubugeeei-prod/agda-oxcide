{-# OPTIONS --without-K #-}
-- feature: without_k/pattern_matching
-- expect: accept
-- A closed equation between constructors such as `true ≡ true` is solved
-- by the constructor rule rather than deletion, so this match is allowed.
module ch32_without_k.ex06_closed_equation_refl where

open import Agda.Builtin.Bool
open import Agda.Builtin.Equality

only-refl : (p : true ≡ true) → p ≡ refl
only-refl refl = refl
