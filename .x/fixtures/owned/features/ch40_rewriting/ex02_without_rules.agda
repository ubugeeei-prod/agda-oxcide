-- feature: rewriting/by_example
-- expect: reject
-- agda-error: n != n + zero of type Nat
-- Without the rules, `n + zero` does not reduce to `n`.
module ch40_rewriting.ex02_without_rules where

open import Agda.Builtin.Equality
open import Agda.Builtin.Nat

cong : {A B : Set} (f : A → B) {x y : A} → x ≡ y → f x ≡ f y
cong f refl = refl

+comm : {m n : Nat} → m + n ≡ n + m
+comm {m = zero}  = refl
+comm {m = suc m} = cong suc (+comm {m = m})
