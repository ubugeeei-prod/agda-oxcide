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

add : Natural → Natural → Natural
add first m = m
add (next n) m = next (add n m)

induct : (P : Natural → Set) → P first →
  ((n : Natural) → P n → P (next n)) → (n : Natural) → P n
induct P base step first = base
induct P base step (next n) = step n (induct P base step n)

compiled-add : Natural → Natural → Natural
compiled-add = induct (λ _ → Natural → Natural)
  (λ m → m) (λ n recurse m → next (recurse m))

addition-compilation : (n m : Natural) → compiled-add n m ≡ add n m
addition-compilation first m = refl
addition-compilation (next n) m rewrite addition-compilation n m = refl

shadow : (A : Set₁) → Set₁
shadow Set = Set
shadow-correspondence : (A : Set₁) → shadow A ≡ A
shadow-correspondence A = refl

-- This source-level example does not refine native name reservation, declaration
-- ordering, signature transactions, or diagnostic locations. The addition law
-- proves the semantic induction schema, not the native pattern compiler.
