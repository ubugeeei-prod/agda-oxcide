{-# OPTIONS --cubical #-}
-- feature: cubical/partial-elements
-- expect: accept
module ch45_cubical.ex47_sub_on_faces where

-- Elements of `Partial φ A` are compared only where `φ` holds, so
-- `inS a` has type `A [ φ ↦ u ]` whenever `a` agrees with `u` on `φ`,
-- even where it differs off the face. Agda.Builtin.Cubical.Equiv's
-- `equivProof` relies on this.

open import Agda.Builtin.Nat
open import Agda.Builtin.Sigma
open import Agda.Builtin.Cubical.Sub renaming (Sub to _[_↦_]; primSubOut to outS)
open import ch45_cubical.ex01_path_basics

total : (u : Partial i1 Nat) → Nat [ i1 ↦ u ]
total u = inS (u 1=1)

onFace : (i : I) → Nat [ i ↦ (λ { (i = i1) → 0 }) ]
onFace i = inS 0

twoFaces : (i : I) → Nat [ i ∨ ~ i ↦ (λ { (i = i0) → 0 ; (i = i1) → 0 }) ]
twoFaces i = inS 0

empty : (u : Partial i0 Nat) → Nat [ i0 ↦ u ]
empty u = inS 5

offFace : (p : 1 ≡ 0) (i : I) → Nat [ i ↦ (λ { (i = i1) → 0 }) ]
offFace p i = inS (p i)

meet : (p : 1 ≡ 0) (i j : I) → Nat [ i ∧ j ↦ (λ { (i = i1) (j = i1) → 0 }) ]
meet p i j = inS (p (i ∧ j))

again : (φ : I) (u : Partial φ Nat) → Nat [ φ ↦ u ] → Nat [ φ ↦ u ]
again φ u x = inS (outS x)

isContr : Set → Set
isContr A = Σ A (λ x → (y : A) → x ≡ y)

contr′ : {A : Set} → isContr A → (φ : I) → (u : Partial φ A) → A
contr′ (c , p) φ u = hcomp (λ i → λ { (φ = i1) → p (u 1=1) i ; (φ = i0) → c }) c

centre : (A : Set) (c : isContr A) (ψ : I) (f : Partial ψ A) → A [ ψ ↦ f ]
centre A c ψ f = inS (contr′ c ψ f)

-- Compositions compare their sides only where their formula holds.
sides : (A : Set) (a b : A) (q : b ≡ a) (i : I) →
        hcomp {A = A} {φ = i} (λ j → λ { (i = i1) → a }) a
          ≡ hcomp {φ = i} (λ j _ → q i) a
sides A a b q i = refl
