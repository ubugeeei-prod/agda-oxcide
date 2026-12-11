-- feature: with_abstraction/usage
-- expect: accept
-- `with` matches on an intermediate result; each following clause repeats
-- the left-hand side and adds the result after a vertical bar.
module ch23_withabstraction.ex01_filter_full_lhs where

open import Agda.Builtin.Bool
open import Agda.Builtin.List

filter : {A : Set} → (A → Bool) → List A → List A
filter p [] = []
filter p (x ∷ xs) with p x
filter p (x ∷ xs) | true  = x ∷ filter p xs
filter p (x ∷ xs) | false = filter p xs
