{-# OPTIONS --cohesion --flat-split #-}
-- feature: flat/flat-split
-- expect: accept
-- note: adapted from the Agda user manual (flat), MIT license
module ch48_flat.ex09_flat_subst where

-- Refining crisp variables needs a crisp equality proof.

open import Agda.Builtin.Equality

flatSubst : {@♭ A : Set} {P : A → Set} (@♭ x y : A) (@♭ eq : x ≡ y) → P x → P y
flatSubst x .x refl p = p
