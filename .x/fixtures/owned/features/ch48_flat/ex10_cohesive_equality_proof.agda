{-# OPTIONS --cohesion --flat-split #-}
-- feature: flat/flat-split
-- expect: reject
-- agda-error: I'm not sure if there should be a case for the constructor refl,
module ch48_flat.ex10_cohesive_equality_proof where

-- An ordinary equality proof cannot refine crisp variables.

open import Agda.Builtin.Equality

flatSubst : {@♭ A : Set} {P : A → Set} (@♭ x y : A) (eq : x ≡ y) → P x → P y
flatSubst x .x refl p = p
