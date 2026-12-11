-- feature: built_ins/sigma
-- expect: accept
-- note: adapted from the Agda user manual (built-ins), MIT license
module ch19_built_ins.ex03_sigma_binding where

-- `SIGMA` binds a universe-polymorphic record of dependent pairs.

open import Agda.Primitive

record Σ {a b} (A : Set a) (B : A → Set b) : Set (a ⊔ b) where
  constructor _,_
  field
    fst : A
    snd : B fst

open Σ public
infixr 4 _,_

{-# BUILTIN SIGMA Σ #-}

swapType : ∀ {a} {A B : Set a} → Σ A (λ _ → B) → Σ B (λ _ → A)
swapType (x , y) = y , x
