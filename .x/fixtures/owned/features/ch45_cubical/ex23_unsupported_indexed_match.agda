{-# OPTIONS --cubical #-}
-- feature: cubical/indexed-inductive-types
-- expect: accept
-- note: Agda reports UnsupportedIndexedMatch for sucInjEq, head, and argh.
module ch45_cubical.ex23_unsupported_indexed_match where

-- Matches that rely on constructor injectivity, or on an equation in a
-- Setω family, are accepted with a warning: they do not compute on
-- transports. Going through `apEq` computes, and absurd clauses need no
-- special handling.

open import Agda.Builtin.Nat
open import ch45_cubical.ex01_path_basics
open import ch45_cubical.ex22_indexed_transport

data Vec (A : Set) : Nat → Set where
  []  : Vec A zero
  _∷_ : {n : Nat} → A → Vec A n → Vec A (suc n)

sucInjEq : {n k : Nat} → Eq (suc n) (suc k) → Eq n k
sucInjEq reflEq = reflEq

head : {n : Nat} {A : Set} → Vec A (suc n) → A
head (x ∷ _) = x

apEq : {A B : Set} (f : A → B) {x y : A} → Eq x y → Eq (f x) (f y)
apEq f reflEq = reflEq

sucInjEq′ : {n k : Nat} → Eq (suc n) (suc k) → Eq n k
sucInjEq′ = apEq λ { (suc n) → n ; zero → zero }

zeroNotSuc : {n : Nat} {A : Set} → Eq zero (suc n) → A
zeroNotSuc ()

data Argh (ℓ : Level) : Level → Setω where
  argh : {ℓ′ : Level} → Argh ℓ ℓ′ → Argh ℓ ℓ′

argh? : {ℓ ℓ′ : Level} → Argh ℓ ℓ′ → Nat
argh? (argh _) = zero
