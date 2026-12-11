-- feature: with_abstraction/with_equality
-- expect: accept
-- `with p ← e in eq` remembers the equation `e ≡ p`; it can be used later,
-- for instance to rewrite a second stuck call.
-- note: adapted from the Agda user manual (with-abstraction), MIT license
module ch23_withabstraction.ex23_abstraction_equality where

open import Agda.Builtin.Bool
open import Agda.Builtin.List
open import Agda.Builtin.Nat
open import Agda.Builtin.Sigma
open import Agda.Builtin.Equality

double : Nat → Σ Nat (λ m → Σ Nat (λ n → m + m ≡ n))
double m with n ← m + m in eq = m , n , eq

filter : {A : Set} → (A → Bool) → List A → List A
filter p [] = []
filter p (x ∷ xs) with p x
... | true  = x ∷ filter p xs
... | false = filter p xs

cong : {A B : Set} (f : A → B) → ∀ {x y} → x ≡ y → f x ≡ f y
cong f refl = refl

filter-filter : ∀ {A} p (xs : List A) → filter p (filter p xs) ≡ filter p xs
filter-filter p []       = refl
filter-filter p (x ∷ xs) with p x in eq
... | false = filter-filter p xs
... | true rewrite eq = cong (x ∷_) (filter-filter p xs)
