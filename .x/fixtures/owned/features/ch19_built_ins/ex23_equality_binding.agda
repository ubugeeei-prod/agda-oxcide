-- feature: built_ins/equality
-- expect: accept
-- note: adapted from the Agda user manual (built-ins), MIT license
module ch19_built_ins.ex23_equality_binding where

-- `EQUALITY` binds the identity type, which enables `rewrite`.

open import Agda.Builtin.Nat

infix 4 _≡_
data _≡_ {a} {A : Set a} (x : A) : A → Set a where
  refl : x ≡ x

{-# BUILTIN EQUALITY _≡_ #-}

cong : {A B : Set} (f : A → B) {x y : A} → x ≡ y → f x ≡ f y
cong f refl = refl

+-zero : ∀ n → n + 0 ≡ n
+-zero zero    = refl
+-zero (suc n) = cong suc (+-zero n)

viaRewrite : ∀ n → suc (n + 0) ≡ suc n
viaRewrite n rewrite +-zero n = refl
