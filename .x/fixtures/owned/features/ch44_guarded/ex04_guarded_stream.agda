{-# OPTIONS --guarded #-}
-- feature: guarded/guarded-recursion
-- expect: accept
module ch44_guarded.ex04_guarded_stream where

-- A guarded recursive type puts its recursive occurrence under ▹. With a
-- delayed fixed-point combinator, which is postulated here as in Agda's
-- own tests, streams are defined without a termination argument.

open import ch44_guarded.ex01_later_modality

postulate
  dfix : {A : Set} → (▹ A → A) → ▹ A

fix : {A : Set} → (▹ A → A) → A
fix f = f (dfix f)

data GStream (A : Set) : Set where
  cons : A → ▹ GStream A → GStream A

repeat : {A : Set} → A → GStream A
repeat a = fix (λ later → cons a later)

mapS : {A B : Set} → (A → B) → GStream A → GStream B
mapS {A} {B} f = fix step
  where
  step : ▹ (GStream A → GStream B) → GStream A → GStream B
  step rec (cons x xs) = cons (f x) (rec ⊛ xs)
