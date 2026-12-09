{-# OPTIONS --safe --without-K #-}
module elaborator where
open import Agda.Builtin.Equality using (_≡_; refl)

explicit : (A : Set) → A → A
explicit A value = value
hidden : {A : Set} → A → A
hidden value = value

-- Inserting a hidden lambda and its explicit value binder preserves identity.
hidden-lambda-correspondence : (A : Set) (value : A) →
  hidden {A} value ≡ explicit A value
hidden-lambda-correspondence A value = refl

data Natural : Set where
  first : Natural
  next : Natural → Natural

one : Natural
one = next first
constructor-correspondence : explicit Natural one ≡ next first
constructor-correspondence = refl
-- This source-level example does not refine native name reservation, declaration
-- ordering, signature transactions, or diagnostic locations.
