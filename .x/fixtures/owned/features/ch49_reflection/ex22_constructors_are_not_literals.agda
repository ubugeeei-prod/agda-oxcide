-- feature: reflection/terms
-- expect: reject
-- agda-error: != lit (nat 2) of type Term
module ch49_reflection.ex22_constructors_are_not_literals where

-- The term that `unquote` builds from constructors is not a literal, even
-- though both denote the same number.

open import Agda.Builtin.Equality
open import Agda.Builtin.Nat
open import Agda.Builtin.Reflection
open import Agda.Builtin.Unit

give : Term → Term → TC ⊤
give t hole = unify hole t

back : quoteTerm (unquote (give (quoteTerm (suc (suc zero))))) ≡ lit (nat 2)
back = refl
