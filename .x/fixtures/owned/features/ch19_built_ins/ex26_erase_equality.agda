-- feature: built_ins/equality/erase_equality
-- expect: accept
module ch19_built_ins.ex26_erase_equality where

-- `primEraseEquality e` reduces to `refl` once both sides are
-- definitionally equal, whatever proof `e` was.

open import Agda.Builtin.Nat
open import Agda.Builtin.Equality
open import Agda.Builtin.Equality.Erase

cong : {A B : Set} (f : A → B) {x y : A} → x ≡ y → f x ≡ f y
cong f refl = refl

+-zero : ∀ n → n + 0 ≡ n
+-zero zero    = refl
+-zero (suc n) = cong suc (+-zero n)

fast : ∀ n → n + 0 ≡ n
fast n = primEraseEquality (+-zero n)

closed : fast 1000 ≡ refl
closed = refl
