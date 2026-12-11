{-# OPTIONS --guardedness #-}
-- feature: coinduction/musical
-- expect: accept
-- note: adapted from the Agda user manual (coinduction), MIT license
module ch42_coinduction.ex18_stream_processors where

-- Guardedness combines with structural recursion. `eat` corecurses into the
-- output stream and recurses structurally on the inductive `get` steps.

open import Agda.Builtin.Coinduction

data Stream (A : Set) : Set where
  _∷_ : A → ∞ (Stream A) → Stream A

data SP (A B : Set) : Set where
  get : (A → SP A B) → SP A B
  put : B → ∞ (SP A B) → SP A B

eat : {A B : Set} → SP A B → Stream A → Stream B
eat (get f)    (a ∷ as) = eat (f a) (♭ as)
eat (put b sp) as       = b ∷ ♯ eat (♭ sp) as

_∘_ : {A B C : Set} → SP B C → SP A B → SP A C
get f₁    ∘ put x sp₂ = f₁ x ∘ ♭ sp₂
put x sp₁ ∘ sp₂       = put x (♯ (♭ sp₁ ∘ sp₂))
sp₁       ∘ get f₂    = get (λ x → sp₁ ∘ f₂ x)
