{-# OPTIONS --cubical #-}
-- feature: cubical/hcomp
-- expect: reject
-- agda-error: y != x of type A
module ch45_cubical.ex16_hcomp_base_mismatch where

-- The base of an `hcomp` must agree with the sides at `j = i0`. Here the
-- base is `q i`, whose `i = i0` end is `y`, while the side there is `x`.

open import ch45_cubical.ex01_path_basics

badComp : {A : Set} {x y z : A} → x ≡ y → y ≡ z → x ≡ z
badComp {x = x} p q i = hcomp (λ { j (i = i0) → x
                                 ; j (i = i1) → q j })
                              (q i)
