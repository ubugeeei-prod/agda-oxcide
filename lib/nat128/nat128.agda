{-# OPTIONS --safe --without-K #-}
module nat128 where

open import Agda.Builtin.Bool
open import Agda.Builtin.Equality
open import Agda.Builtin.Maybe
open import Agda.Builtin.Nat

checked : Nat → Nat → Maybe Nat
checked limit n with n < limit
... | true = just n
... | false = nothing

exact : ∀ limit n → (n < limit) ≡ true → checked limit n ≡ just n
exact limit n p with n < limit
... | true = refl
... | false with p
...   | ()

overflow : ∀ limit n → (n < limit) ≡ false → checked limit n ≡ nothing
overflow limit n p with n < limit
... | false = refl
... | true with p
...   | ()
