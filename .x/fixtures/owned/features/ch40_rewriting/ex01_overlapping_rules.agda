{-# OPTIONS --rewriting #-}
-- feature: rewriting/by_example
-- expect: accept
-- Rewrite rules make `m + zero` and `m + suc n` compute, so the naive
-- commutativity proof goes through.
-- note: adapted from the Agda user manual (rewriting), MIT license
module ch40_rewriting.ex01_overlapping_rules where

open import Agda.Builtin.Equality
open import Agda.Builtin.Equality.Rewrite
open import Agda.Builtin.Nat

cong : {A B : Set} (f : A → B) {x y : A} → x ≡ y → f x ≡ f y
cong f refl = refl

+zero : {m : Nat} → m + zero ≡ m
+zero {m = zero}  = refl
+zero {m = suc m} = cong suc +zero

+suc : {m n : Nat} → m + suc n ≡ suc (m + n)
+suc {m = zero}  = refl
+suc {m = suc m} = cong suc +suc

{-# REWRITE +zero +suc #-}

+comm : {m n : Nat} → m + n ≡ n + m
+comm {m = zero}  = refl
+comm {m = suc m} = cong suc (+comm {m = m})
