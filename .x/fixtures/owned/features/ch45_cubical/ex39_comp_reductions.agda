{-# OPTIONS --cubical #-}
-- feature: cubical/comp
-- expect: accept
module ch45_cubical.ex39_comp_reductions where

-- `comp A u a` composes along a line of types. With a total side it is
-- the side at `i1`. Otherwise it is an `hcomp` at `A i1` whose sides and
-- base are transported forwards to `i1`, so it composes functions
-- pointwise and computes like `hcomp` along a constant line.

open import Agda.Builtin.Nat
open import ch45_cubical.ex01_path_basics renaming (primComp to comp)

total : (A : Set) (x : A) → comp (λ _ → A) {i1} (λ _ _ → x) x ≡ x
total A x = refl

compPath : {A : Set} {x y z : A} → x ≡ y → y ≡ z → x ≡ z
compPath {A = A} {x = x} p q i =
  comp (λ _ → A) (λ j → λ { (i = i0) → x ; (i = i1) → q j }) (p i)

start : {A : Set} {x y z : A} (p : x ≡ y) (q : y ≡ z) → compPath p q i0 ≡ x
start p q = refl

constant : {x y z : Nat} (p : x ≡ y) (q : y ≡ z) (i : I) →
           compPath p q i
             ≡ hcomp (λ j → λ { (i = i0) → x ; (i = i1) → q j }) (p i)
constant p q i = refl

pointwise : (r : I) (f : Nat → Nat) (n : Nat) →
            comp (λ _ → Nat → Nat) (λ i → λ { (r = i1) → f }) f n
              ≡ comp (λ _ → Nat) (λ i → λ { (r = i1) → f n }) (f n)
pointwise r f n = refl

unfold : (A : I → Set) (r : I) (a : A i0) →
         comp A (λ i → λ { (r = i1) → transp (λ j → A (i ∧ j)) (~ i) a }) a
           ≡ hcomp (λ i → λ { (r = i1) →
                       transp (λ j → A (i ∨ j)) i
                         (transp (λ j → A (i ∧ j)) (~ i) a) })
                   (transp A i0 a)
unfold A r a = refl
