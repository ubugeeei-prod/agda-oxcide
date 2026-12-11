-- feature: with_abstraction/usage
-- expect: accept
-- When the original patterns are unchanged, `...` stands for them.
module ch23_withabstraction.ex02_filter_ellipsis where

open import Agda.Builtin.Bool
open import Agda.Builtin.List

filter : {A : Set} → (A → Bool) → List A → List A
filter p [] = []
filter p (x ∷ xs) with p x
... | true  = x ∷ filter p xs
... | false = filter p xs
