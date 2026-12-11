{-# OPTIONS --rewriting #-}
-- feature: built_ins/rewriting
-- expect: accept
module ch19_built_ins.ex40_rewriting_relation where

-- `REWRITE` names the relation of rewrite rules; here it is the built-in
-- equality, as in `Agda.Builtin.Equality.Rewrite`.

open import Agda.Builtin.Nat
open import Agda.Builtin.Equality

{-# BUILTIN REWRITE _≡_ #-}

postulate
  +-zero : ∀ n → n + 0 ≡ n

{-# REWRITE +-zero #-}

byRule : ∀ n → n + 0 ≡ n
byRule n = refl
