{-# OPTIONS --cubical #-}
-- feature: cubical/hcomp
-- expect: reject
-- agda-error: must be fully applied
module ch45_cubical.ex34_hcomp_not_fully_applied where

-- `hcomp` is checked at its applications, where its sides and base are
-- known. It cannot be used without its base.

open import Agda.Builtin.Nat
open import ch45_cubical.ex01_path_basics

lid : (u : I → Partial i1 Nat) → Nat → Nat
lid u = hcomp u
