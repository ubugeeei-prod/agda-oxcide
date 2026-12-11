{-# OPTIONS --guardedness #-}
-- feature: coinduction/eta-pragma
-- expect: accept
-- note: adapted from the Agda user manual (coinduction), MIT license
module ch42_coinduction.ex14_eta_pragma_colist where

-- The ETA pragma forces eta-equality on a coinductive record. It is safe for colists because
-- the choice between constructors blocks infinite expansion.

open import Agda.Builtin.Equality

mutual
  data Colist (A : Set) : Set where
    []  : Colist A
    _∷_ : A → ∞Colist A → Colist A

  record ∞Colist (A : Set) : Set where
    coinductive
    constructor delay
    field
      force : Colist A

open ∞Colist

{-# ETA ∞Colist #-}

eta : {A : Set} (xs : ∞Colist A) → xs ≡ delay (force xs)
eta xs = refl
