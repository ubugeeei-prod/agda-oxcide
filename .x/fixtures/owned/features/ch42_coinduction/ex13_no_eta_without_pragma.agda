{-# OPTIONS --guardedness #-}
-- feature: coinduction/eta-pragma
-- expect: reject
-- agda-error: != delay (force xs)
module ch42_coinduction.ex13_no_eta_without_pragma where

-- Without eta, a coinductive value is not definitionally equal to the
-- record rebuilt from its fields.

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

eta : {A : Set} (xs : ∞Colist A) → xs ≡ delay (force xs)
eta xs = refl
