{-# OPTIONS --cubical --flat-split #-}
-- feature: flat/cubical
-- expect: accept
-- note: Agda reports UnsupportedIndexedMatch for flatSubst.
module ch48_flat.ex12_flat_split_under_cubical where

-- In Cubical Agda, a function that matches on a crisp argument is
-- accepted with an UnsupportedIndexedMatch warning and may not compute
-- on transports.

open import Agda.Builtin.Equality

flatSubst : {@♭ A : Set} {P : A → Set} (@♭ x y : A) (@♭ eq : x ≡ y) → P x → P y
flatSubst x .x refl p = p
