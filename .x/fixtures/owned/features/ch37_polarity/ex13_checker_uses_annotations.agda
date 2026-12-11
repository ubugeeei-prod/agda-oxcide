{-# OPTIONS --polarity #-}
-- feature: polarity/positivity_checking
-- expect: accept
-- Annotations help the positivity checker where it cannot infer
-- polarity: `apply-pattern-match u id D` uses `D` strictly positively.
-- note: adapted from the Agda user manual (polarity), MIT license
module ch37_polarity.ex13_checker_uses_annotations where

open import Agda.Builtin.Nat

apply-pattern-match : {A B : Set₁} → Nat → (@++ A → B) → @++ A → B
apply-pattern-match zero    f = f
apply-pattern-match (suc n) f = f

id : {A : Set₁} → @++ A → A
id x = x

data D : Set where
  node : (u : Nat) → apply-pattern-match u id D → D
