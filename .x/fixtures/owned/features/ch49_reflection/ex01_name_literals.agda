-- feature: reflection/names
-- expect: accept
-- note: adapted from the Agda user manual (reflection), MIT license
module ch49_reflection.ex01_name_literals where

-- `quote` turns an in-scope name into a `Name` literal. Name literals
-- appear in terms and in patterns, and they compare and print.

open import Agda.Builtin.Bool
open import Agda.Builtin.Equality
open import Agda.Builtin.Nat
open import Agda.Builtin.Reflection
open import Agda.Builtin.String

isNat : Name → Bool
isNat (quote Nat) = true
isNat _           = false

natIsNat : isNat (quote Nat) ≡ true
natIsNat = refl

boolIsNot : isNat (quote Bool) ≡ false
boolIsNot = refl

sameName : primQNameEquality (quote suc) (quote suc) ≡ true
sameName = refl

shown : primShowQName (quote zero) ≡ "Agda.Builtin.Nat.Nat.zero"
shown = refl
