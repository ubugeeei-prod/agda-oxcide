-- feature: instance_arguments/overlap
-- expect: accept
-- Marking the candidate that should not be used INCOHERENT resolves the
-- ambiguity.
module ch38_instancearguments.ex17_incoherent where

open import Agda.Builtin.Int

it : {A : Set} → {{A}} → A
it {{x}} = x

postulate
  C : Set → Set → Set
  instance
    CIa : ∀ {a} → C Int a
    CaI : ∀ {a} → C a Int

{-# OVERLAPS CIa #-}
{-# INCOHERENT CaI #-}

pick : C Int Int
pick = it
