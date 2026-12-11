{-# OPTIONS --cubical --erasure #-}
-- feature: cubical/modalities
-- expect: reject
-- agda-error: This clause has target type P x which is not usable at the required
module ch45_cubical.ex25_erased_motive_match where

-- Indexed matching transports the clause's arguments, so their types
-- must be usable as terms. An erased motive cannot appear in that
-- transport.

open import ch45_cubical.ex22_indexed_transport

subst : {A : Set} {x y : A} (@0 P : A → Set) → Eq x y → P x → P y
subst _ reflEq p = p
