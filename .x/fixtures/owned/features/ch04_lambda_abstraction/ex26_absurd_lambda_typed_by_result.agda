-- feature: lambda_abstraction/absurd lambda
-- expect: accept
module ch04_lambda_abstraction.ex26_absurd_lambda_typed_by_result where

-- An absurd lambda given to a constructor learns its domain from the
-- result type: the indices of `cons` are known only once `Fresh (x ∷ [])`
-- is compared with the constructor's result.

open import Agda.Builtin.List

data Empty : Set where

data _∈_ {A : Set} (a : A) : List A → Set where
  here : ∀ {as} → a ∈ (a ∷ as)

data Fresh {A : Set} : List A → Set where
  none : Fresh []
  cons : ∀ {x xs} → (x ∈ xs → Empty) → Fresh xs → Fresh (x ∷ xs)

one : ∀ {A : Set} (x : A) → Fresh (x ∷ [])
one x = cons (λ ()) none
