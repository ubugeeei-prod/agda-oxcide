{-# OPTIONS --prop #-}
-- feature: prop/usage
-- expect: accept
-- A record in Set may have fields in Prop; two records with equal Set
-- fields are equal, whatever their proofs.
-- note: adapted from the Agda user manual (prop), MIT license
module ch31_prop.ex06_prop_fields where

open import Agda.Builtin.Nat
open import Agda.Builtin.Equality

data ⊥ : Prop where
record ⊤ : Prop where
  constructor tt

_≤_ : Nat → Nat → Prop
zero  ≤ y     = ⊤
suc x ≤ zero  = ⊥
suc x ≤ suc y = x ≤ y

record Fin (n : Nat) : Set where
  constructor _[_]
  field
    ⟦_⟧   : Nat
    proof : suc ⟦_⟧ ≤ n

open Fin

Fin-≡ : ∀ {n} (x y : Fin n) → ⟦ x ⟧ ≡ ⟦ y ⟧ → x ≡ y
Fin-≡ x y refl = refl
