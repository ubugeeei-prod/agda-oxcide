-- feature: syntax_declarations/implicit_arguments
-- expect: accept
-- note: adapted from the Agda user manual (syntax-declarations), MIT license
module ch15_syntaxdeclarations.ex08_implicit_hole where

-- A syntax declaration may mention an implicit argument, here making the
-- type of `id` visible as `x ∈ A`.

open import Agda.Builtin.Nat
open import Agda.Builtin.Equality

id : {A : Set} → A → A
id x = x

syntax id {A} x = x ∈ A

annotated : 3 ∈ Nat ≡ 3
annotated = refl
