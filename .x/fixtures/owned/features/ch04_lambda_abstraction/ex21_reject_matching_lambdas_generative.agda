-- feature: lambda_abstraction/pattern lambda internals
-- expect: reject
-- agda-error: Because they are distinct extended lambdas
module ch04_lambda_abstraction.ex21_reject_matching_lambdas_generative where

-- Each pattern lambda becomes a fresh function definition, so two pattern
-- lambdas with the same clauses are not definitionally equal.

open import Agda.Builtin.Bool
open import Agda.Builtin.Equality

_==_ : (f g : Bool → Bool) → Set
f == g = f ≡ g

not-equal : (λ { true → true ; false → false })
         == (λ { true → true ; false → false })
not-equal = refl
