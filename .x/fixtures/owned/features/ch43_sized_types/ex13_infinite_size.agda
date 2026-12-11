{-# OPTIONS --sized-types #-}
-- feature: sized-types/size-infinity
-- expect: accept
-- note: adapted from the Agda user manual (sized-types), MIT license
module ch43_sized_types.ex13_infinite_size where

-- An ordinary list has no size, so membership asks for a language of
-- size ∞, which is defined to every depth.

open import Agda.Builtin.Size
open import Agda.Builtin.Bool
open import Agda.Builtin.List
open import ch43_sized_types.ex11_sized_languages

_∈_ : {A : Set} → List A → Lang ∞ A → Bool
[]      ∈ a = ν a
(x ∷ w) ∈ a = w ∈ δ a x
