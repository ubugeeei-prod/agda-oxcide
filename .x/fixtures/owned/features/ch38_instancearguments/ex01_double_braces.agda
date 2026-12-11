-- feature: instance_arguments/usage
-- expect: accept
-- Instance arguments use `{{ }}` or `⦃ ⦄`; an instance argument in the
-- context solves the instance argument of a call.
module ch38_instancearguments.ex01_double_braces where

open import Agda.Builtin.Bool
open import Agda.Builtin.List

record Eq (A : Set) : Set where
  field _==_ : A → A → Bool

open Eq {{...}}

_||_ : Bool → Bool → Bool
true  || _ = true
false || y = y

elem : {A : Set} {{eqA : Eq A}} → A → List A → Bool
elem x (y ∷ xs) = (x == y) || elem x xs
elem x []       = false

elem′ : {A : Set} ⦃ eqA : Eq A ⦄ → A → List A → Bool
elem′ ⦃ eqA ⦄ x (y ∷ xs) = Eq._==_ eqA x y || elem′ ⦃ eqA ⦄ x xs
elem′ x [] = false
