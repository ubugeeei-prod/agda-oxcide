{-# OPTIONS --cubical #-}
-- feature: cubical/hcomp
-- expect: accept
module ch45_cubical.ex33_hcomp_type_formers where

-- `hcomp` with a total side is the side at `i1`. Composition of functions
-- composes their results pointwise. Path composition is a composition
-- whose sides are given by a lambda over the box's direction.

open import Agda.Builtin.Nat
open import ch45_cubical.ex01_path_basics

compPath : {A : Set} {x y z : A} → x ≡ y → y ≡ z → x ≡ z
compPath {x = x} p q i = hcomp (λ { j (i = i0) → x ; j (i = i1) → q j }) (p i)

start : {A : Set} {x y z : A} (p : x ≡ y) (q : y ≡ z) → compPath p q i0 ≡ x
start p q = refl

total : {A : Set} {a b : A} (p : a ≡ b) → hcomp {φ = i1} (λ j _ → p j) a ≡ b
total p = refl

pointwise : (f : Nat → Nat) (n : Nat) (i : I) →
            hcomp {A = Nat → Nat} {φ = i} (λ _ _ → f) f n
              ≡ hcomp {A = Nat} {φ = i} (λ _ _ → f n) (f n)
pointwise f n i = refl
