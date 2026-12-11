{-# OPTIONS --guardedness #-}
-- feature: built_ins/coinduction
-- expect: accept
-- note: adapted from the Agda user manual (built-ins), MIT license
module ch19_built_ins.ex36_coinduction_builtins where

-- `INFINITY`, `SHARP`, and `FLAT` bind the postulates of the musical
-- notation for coinduction: delayed values `∞ A`, delay `♯_`, force `♭`.

postulate
  ∞  : ∀ {a} (A : Set a) → Set a
  ♯_ : ∀ {a} {A : Set a} → A → ∞ A
  ♭  : ∀ {a} {A : Set a} → ∞ A → A

{-# BUILTIN INFINITY ∞  #-}
{-# BUILTIN SHARP    ♯_ #-}
{-# BUILTIN FLAT     ♭  #-}

infix 1000 ♯_

data Stream (A : Set) : Set where
  _∷_ : A → ∞ (Stream A) → Stream A

infixr 5 _∷_

repeat : {A : Set} → A → Stream A
repeat a = a ∷ ♯ repeat a

head : {A : Set} → Stream A → A
head (a ∷ _) = a

tail : {A : Set} → Stream A → Stream A
tail (_ ∷ as) = ♭ as
