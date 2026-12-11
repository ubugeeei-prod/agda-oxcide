{-# OPTIONS --without-K --exact-split #-}
{-# OPTIONS --no-sized-types #-}
-- feature: pragmas/options
-- expect: accept
-- OPTIONS pragmas at the top of a file set file-local options; several
-- pragmas and several options per pragma are allowed.
module ch41_pragmas.ex12_options_pragma where

open import Agda.Builtin.Equality

sym : {A : Set} {x y : A} → x ≡ y → y ≡ x
sym refl = refl
