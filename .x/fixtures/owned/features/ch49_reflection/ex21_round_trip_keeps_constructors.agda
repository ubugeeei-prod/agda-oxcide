-- feature: reflection/terms
-- expect: accept
module ch49_reflection.ex21_round_trip_keeps_constructors where

-- Quoting what `unquote` built gives back the reflected term that was
-- unquoted: a natural number written with constructors stays
-- constructors, and a literal stays a literal.

open import Agda.Builtin.Equality
open import Agda.Builtin.List
open import Agda.Builtin.Nat
open import Agda.Builtin.Reflection
open import Agda.Builtin.Unit

give : Term → Term → TC ⊤
give t hole = unify hole t

two : Term
two = quoteTerm (suc (suc zero))

roundTrip : quoteTerm (unquote (give two)) ≡ two
roundTrip = refl

zeroStays : quoteTerm (unquote (give (quoteTerm zero))) ≡ con (quote zero) []
zeroStays = refl

literalStays : quoteTerm (unquote (give (quoteTerm 7))) ≡ lit (nat 7)
literalStays = refl

underBinders : quoteTerm (λ (n : Nat) → unquote (give (var 0 [])) + 1)
             ≡ quoteTerm (λ (n : Nat) → n + 1)
underBinders = refl
