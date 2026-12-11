-- feature: with_abstraction/alternatives
-- expect: accept
-- Inside a right-hand side, a pattern lambda passed to `case_of_` replaces
-- a with-abstraction; the dependent variant takes the motive explicitly.
-- note: adapted from the Agda user manual (with-abstraction), MIT license
module ch23_withabstraction.ex24_case_alternative where

open import Agda.Builtin.Bool
open import Agda.Builtin.List

case_of_ : ∀ {a b} {A : Set a} {B : Set b} → A → (A → B) → B
case x of f = f x

case_returning_of_ : ∀ {a b} {A : Set a} (x : A) (B : A → Set b) →
                     (∀ x → B x) → B x
case x returning B of f = f x

filter : {A : Set} → (A → Bool) → List A → List A
filter p [] = []
filter p (x ∷ xs) =
  case p x of
  λ { true  → x ∷ filter p xs
    ; false → filter p xs
    }

not : Bool → Bool
not b = case b returning (λ _ → Bool) of λ { true → false ; false → true }
