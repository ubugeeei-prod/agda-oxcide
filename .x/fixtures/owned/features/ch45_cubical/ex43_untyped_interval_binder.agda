{-# OPTIONS --cubical #-}
-- feature: cubical/partial-elements
-- expect: accept
module ch45_cubical.ex43_untyped_interval_binder where

-- A binder without a type, as in `∀ i → Partial φ A`, may range over
-- the interval: its type is found from its uses, in the clause or in the
-- rest of the type. Agda.Builtin.Cubical.HCompU's `hfill` and `fill`
-- have such binders.

open import ch45_cubical.ex01_path_basics renaming (primComp to comp)

middle : {A : Set} (u : ∀ i → Partial i1 A) (j : I) → A
middle u j = u (j ∧ ~ j) 1=1

start : {A : Set} (u : ∀ i → Partial i1 A) → middle u i0 ≡ u i0 1=1
start u = refl

compPath : {A : Set} {x y z : A} (p : x ≡ y) (q : y ≡ z) → x ≡ z
compPath {x = x} p q i = hcomp sides (p i)
  where
  sides : ∀ j → Partial (i ∨ ~ i) _
  sides j (i = i0) = x
  sides j (i = i1) = q j
