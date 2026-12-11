{-# OPTIONS --cumulativity #-}
-- feature: cumulativity/basics
-- expect: accept
-- With --cumulativity, `Set i =< Set j` whenever `i =< j`: `Nat` also
-- has type `Set₁` and `Set i` for every `i`.
-- note: adapted from the Agda user manual (cumulativity), MIT license
module ch30_cumulativity.ex01_subtyping where

open import Agda.Primitive
open import Agda.Builtin.Nat

_ : Set
_ = Nat

_ : Set₁
_ = Nat

_ : ∀ {i} → Set i
_ = Nat
