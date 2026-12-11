{-# OPTIONS --cubical #-}
-- feature: cubical/comp
-- expect: reject
-- agda-error: y != x of type A
module ch45_cubical.ex40_comp_base_mismatch where

-- Like `hcomp`, the base of a `comp` must agree with its sides at `i0`
-- wherever the formula holds. Here the side at `i = i0` starts at `x`,
-- but the base is `y`.

open import ch45_cubical.ex01_path_basics renaming (primComp to comp)

bad : {A : Set} {x y z : A} → x ≡ y → y ≡ z → x ≡ z
bad {A = A} {x = x} {y} p q i =
  comp (λ _ → A) (λ j → λ { (i = i0) → x ; (i = i1) → q j }) y
