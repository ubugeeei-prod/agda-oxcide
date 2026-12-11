{-# OPTIONS --rewriting #-}
-- feature: rewriting/importing
-- expect: accept
-- Rewrite rules are imported transitively, even private ones: importing
-- only the intermediate module still makes `A` compute to `Nat`.
module ch40_rewriting.ex16_rules_transitive where

open import Agda.Builtin.Nat
import ch40_rewriting.ex15_rules_reexported
open import ch40_rewriting.ex14_rules_helper using (A)

b : A
b = suc zero
