{-# OPTIONS --safe --without-K #-}
module word_select where

open import Agda.Builtin.Bool
open import Agda.Builtin.Equality

select : ∀ {A : Set} → A → A → Bool → A
select no yes false = no
select no yes true = yes

constant : ∀ {A : Set} (x : A) b → select x x b ≡ x
constant x false = refl
constant x true = refl
