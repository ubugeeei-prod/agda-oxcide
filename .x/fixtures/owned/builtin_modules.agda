{-# OPTIONS --safe --without-K #-}
module builtin_modules where

-- Every builtin module binds its builtins once, and importing a module
-- through several paths brings the same bindings again without rebinding.
open import Agda.Builtin.Bool
open import Agda.Builtin.Nat
open import Agda.Builtin.List
open import Agda.Builtin.Maybe
open import Agda.Builtin.Equality
open import Agda.Builtin.Unit
open import Agda.Builtin.Sigma
open import Agda.Builtin.Char
open import Agda.Builtin.String
open import Agda.Builtin.Int
open import Agda.Builtin.Word
open import Agda.Builtin.Strict

answer : 6 * 7 ≡ 42
answer = refl

compared : (3 == 3) ≡ true
compared = refl

characters : primStringToList "ab" ≡ 'a' ∷ 'b' ∷ []
characters = refl

split : primStringUncons "a" ≡ just ('a' , "")
split = refl

shown : primShowInteger (negsuc 1) ≡ "-2"
shown = refl

unit : ⊤
unit = tt

rewritten : (m n : Nat) → m ≡ n → n + 0 ≡ m + 0
rewritten m n p rewrite p = refl
